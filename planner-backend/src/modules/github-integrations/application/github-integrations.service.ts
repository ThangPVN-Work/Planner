import { randomBytes } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import type { Redis } from 'ioredis';
import type { Model } from 'mongoose';
import type { App } from 'octokit';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import { INJECTION_TOKENS } from '../../../common/constants/injection-tokens.constants.js';
import { LIMITS } from '../../../common/domain/planner.constants.js';
import {
  ApiErrorCode,
  UserStatus,
} from '../../../common/domain/planner.enum.js';
import { ensure, required } from '../../../common/domain/planner-error.js';
import type { ConnectedRepository } from '../../../common/domain/planner.types.js';
import {
  MODEL_NAMES,
  type UserDb,
  type WorkspaceDb,
} from '../../../infrastructure/database/planner.schemas.js';
import { UsersService } from '../../users/application/users.service.js';

interface GithubState {
  actorId: string;
  workspaceId: string;
}

@Injectable()
export class GithubIntegrationsService {
  constructor(
    private readonly usersService: UsersService,
    @InjectModel(MODEL_NAMES.USER) private readonly users: Model<UserDb>,
    @InjectModel(MODEL_NAMES.WORKSPACE)
    private readonly workspaces: Model<WorkspaceDb>,
    @Inject(INJECTION_TOKENS.REDIS) private readonly redis: Redis,
    @Inject(INJECTION_TOKENS.GITHUB_APP) private readonly app: App | null,
  ) {}

  private requireApp(): App {
    ensure(this.app, ApiErrorCode.DEPENDENCY, 503);
    return this.app;
  }

  async installationLink(
    identity: AuthenticatedUserType,
    workspaceId: string,
  ): Promise<{ url: string; state: string; expiresAt: string }> {
    const actor = await this.usersService.current(identity);
    await this.assertOwner(actor.id, workspaceId);
    const state = randomBytes(32).toString('base64url');
    await this.redis.set(
      this.stateKey(state),
      JSON.stringify({ actorId: actor.id, workspaceId } satisfies GithubState),
      'EX',
      LIMITS.STATE_SECONDS,
    );
    const appMetadata = await this.requireApp().octokit.request('GET /app');
    const slug = appMetadata.data?.slug;
    ensure(slug, ApiErrorCode.DEPENDENCY, 503);
    const expiresAt = new Date(
      Date.now() + LIMITS.STATE_SECONDS * 1000,
    ).toISOString();
    return {
      url: `https://github.com/apps/${encodeURIComponent(slug)}/installations/new?state=${encodeURIComponent(state)}`,
      state,
      expiresAt,
    };
  }

  async setup(
    identity: AuthenticatedUserType,
    state: string,
    installationId: string,
  ): Promise<{ workspaceId: string; repositories: ConnectedRepository[] }> {
    const actor = await this.usersService.current(identity);
    const raw = await this.redis.getdel(this.stateKey(state));
    ensure(raw, ApiErrorCode.INSTALLATION, 403);
    const saved = JSON.parse(raw) as GithubState;
    ensure(saved.actorId === actor.id, ApiErrorCode.INSTALLATION, 403);
    await this.assertOwner(actor.id, saved.workspaceId);
    return {
      workspaceId: saved.workspaceId,
      repositories: await this.availableForInstallation(installationId),
    };
  }

  async available(
    identity: AuthenticatedUserType,
    workspaceId: string,
    installationId: string,
  ): Promise<ConnectedRepository[]> {
    const actor = await this.usersService.current(identity);
    await this.assertOwner(actor.id, workspaceId);
    return this.availableForInstallation(installationId);
  }

  async connect(
    identity: AuthenticatedUserType,
    workspaceId: string,
    input: {
      githubId: string;
      installationId: string;
      expectedVersion: number;
    },
  ): Promise<ConnectedRepository[]> {
    const actor = await this.usersService.current(identity);
    await this.assertOwner(actor.id, workspaceId);
    const repositories = await this.availableForInstallation(
      input.installationId,
    );
    const repository = required(
      repositories.find((item) => item.githubId === input.githubId),
    );
    const workspace = await this.workspaces
      .findOneAndUpdate(
        {
          _id: workspaceId,
          version: input.expectedVersion,
          'repositories.githubId': { $ne: input.githubId },
          $expr: { $lt: [{ $size: '$repositories' }, LIMITS.REPOSITORIES] },
        },
        { $push: { repositories: repository }, $inc: { version: 1 } },
        { new: true },
      )
      .lean()
      .exec();
    ensure(workspace, ApiErrorCode.WORKSPACE_VERSION, 409);
    return workspace.repositories;
  }

  async list(
    identity: AuthenticatedUserType,
    workspaceId: string,
  ): Promise<ConnectedRepository[]> {
    const actor = await this.usersService.current(identity);
    await this.assertMember(actor.id, workspaceId);
    return required(await this.workspaces.findById(workspaceId).lean().exec())
      .repositories;
  }

  async unlink(
    identity: AuthenticatedUserType,
    workspaceId: string,
    githubId: string,
    expectedVersion: number,
  ): Promise<ConnectedRepository[]> {
    const actor = await this.usersService.current(identity);
    await this.assertOwner(actor.id, workspaceId);
    const workspace = await this.workspaces
      .findOneAndUpdate(
        { _id: workspaceId, version: expectedVersion },
        { $pull: { repositories: { githubId } }, $inc: { version: 1 } },
        { new: true },
      )
      .lean()
      .exec();
    ensure(workspace, ApiErrorCode.WORKSPACE_VERSION, 409);
    return workspace.repositories;
  }

  async receiveWebhook(input: {
    deliveryId: string;
    eventName: string;
    signature: string;
    payload: string;
  }): Promise<void> {
    const dedupeKey = `planner:v1:github-delivery:${input.deliveryId}`;
    if (await this.redis.get(dedupeKey)) return;
    await this.requireApp().webhooks.verifyAndReceive({
      id: input.deliveryId,
      name: input.eventName,
      signature: input.signature,
      payload: input.payload,
    });
    await this.redis.set(dedupeKey, '1', 'EX', 86_400);
  }

  async verifyPullRequest(
    workspaceId: string,
    repositoryId: string,
    number: number,
    url: string,
  ): Promise<void> {
    const workspace = required(
      await this.workspaces.findById(workspaceId).lean().exec(),
    );
    const repository = required(
      workspace.repositories.find((item) => item.githubId === repositoryId),
    );
    const octokit = await this.requireApp().getInstallationOctokit(
      Number(repository.installationId),
    );
    const [owner, repo] = repository.fullName.split('/');
    ensure(owner && repo, ApiErrorCode.EVIDENCE, 422);
    const response = await octokit.request(
      'GET /repos/{owner}/{repo}/pulls/{pull_number}',
      { owner, repo, pull_number: number },
    );
    ensure(
      String(response.data.base.repo.id) === repositoryId &&
        response.data.html_url === url,
      ApiErrorCode.EVIDENCE,
      422,
    );
  }

  private async availableForInstallation(
    installationId: string,
  ): Promise<ConnectedRepository[]> {
    ensure(/^\d+$/.test(installationId), ApiErrorCode.INSTALLATION, 400);
    const octokit = await this.requireApp().getInstallationOctokit(
      Number(installationId),
    );
    const response = await octokit.request('GET /installation/repositories', {
      per_page: 100,
    });
    return response.data.repositories
      .slice(0, LIMITS.REPOSITORIES)
      .map((repo) => ({
        githubId: String(repo.id),
        fullName: repo.full_name,
        installationId,
      }));
  }

  private async assertOwner(
    actorId: string,
    workspaceId: string,
  ): Promise<void> {
    ensure(
      await this.users.exists({
        _id: actorId,
        status: UserStatus.ACTIVE,
        workspace_owner: workspaceId,
      }),
      ApiErrorCode.NOT_FOUND,
      404,
    );
  }

  private async assertMember(
    actorId: string,
    workspaceId: string,
  ): Promise<void> {
    ensure(
      await this.users.exists({
        _id: actorId,
        status: UserStatus.ACTIVE,
        workspace_member: workspaceId,
      }),
      ApiErrorCode.NOT_FOUND,
      404,
    );
  }

  private stateKey(state: string): string {
    return `planner:v1:github-state:${state}`;
  }
}
