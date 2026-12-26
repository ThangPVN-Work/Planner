import { PersistenceErrorMessage } from '../../../common/constants/error-messages.constants.js';
import type { WorkspaceSettings } from '../../../common/domain/planner.types.js';
import { createHash, randomBytes } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import type { UnitOfWork } from '../../../common/application/unit-of-work.js';
import { INJECTION_TOKENS } from '../../../common/constants/injection-tokens.constants.js';
import { LIMITS, PATTERN } from '../../../common/domain/planner.constants.js';
import {
  ApiErrorCode,
  InvitationStatus,
} from '../../../common/domain/planner.enum.js';
import { ensure, required } from '../../../common/domain/planner-error.js';
import type {
  Invitation,
  Page,
  User,
  Workspace,
} from '../../../common/domain/planner.types.js';
import { UsersService } from '../../users/application/users.service.js';
import {
  WORKSPACES_REPOSITORY,
  type WorkspacesRepository,
} from '../domain/workspaces.repository.js';

@Injectable()
export class WorkspacesService {
  constructor(
    private readonly users: UsersService,
    @Inject(WORKSPACES_REPOSITORY)
    private readonly workspaces: WorkspacesRepository,
    @Inject(INJECTION_TOKENS.UNIT_OF_WORK)
    private readonly unitOfWork: UnitOfWork,
  ) {}

  async create(
    identity: AuthenticatedUserType,
    name: string,
    taskPrefix: string,
  ): Promise<Workspace> {
    const actor = await this.users.current(identity);
    return this.unitOfWork.execute((tx) =>
      this.workspaces.create(
        {
          name: name.trim(),
          taskPrefix: taskPrefix.trim().toUpperCase(),
          ownerId: actor.id,
        },
        tx,
      ),
    );
  }

  async list(
    identity: AuthenticatedUserType,
    cursor: string | undefined,
    limit: number,
  ): Promise<Page<Workspace>> {
    const actor = await this.users.current(identity);
    this.assertCursor(cursor);
    const rows = await this.workspaces.list(
      actor.workspace_member,
      cursor,
      limit + 1,
    );
    return this.page(rows, limit);
  }

  async get(
    identity: AuthenticatedUserType,
    workspaceId: string,
  ): Promise<Workspace> {
    const actor = await this.users.current(identity);
    this.assertId(workspaceId);
    ensure(
      await this.workspaces.isMember(actor.id, workspaceId),
      ApiErrorCode.NOT_FOUND,
      404,
    );
    const workspace = required(await this.workspaces.findById(workspaceId));
    return {
      id: workspace.id,
      name: workspace.name,
      taskPrefix: workspace.taskPrefix,
      nextTaskNumber: workspace.nextTaskNumber,
      version: workspace.version,
      repositories: workspace.repositories,
      createdAt: workspace.createdAt,
      updatedAt: workspace.updatedAt,
    };
  }

  async update(
    identity: AuthenticatedUserType,
    workspaceId: string,
    name: string,
    expectedVersion: number,
    settings: WorkspaceSettings = {},
  ): Promise<Workspace> {
    const actor = await this.users.current(identity);
    return this.unitOfWork.execute(async (tx) => {
      await this.assertOwner(actor.id, workspaceId, tx);
      const updated = await this.workspaces.updateName(
        workspaceId,
        name.trim(),
        expectedVersion,
        tx,
        settings,
      );
      ensure(updated, ApiErrorCode.WORKSPACE_VERSION, 409);
      return updated;
    });
  }

  async members(
    identity: AuthenticatedUserType,
    workspaceId: string,
    cursor: string | undefined,
    limit: number,
    query?: string,
  ): Promise<
    Page<
      Pick<User, 'id' | 'displayName' | 'email'> & {
        workspaceRole: string;
        joinedAt?: Date;
      }
    >
  > {
    const actor = await this.users.current(identity);
    ensure(
      await this.workspaces.isMember(actor.id, workspaceId),
      ApiErrorCode.NOT_FOUND,
      404,
    );
    const rows = await this.workspaces.listMembers(
      workspaceId,
      cursor,
      limit + 1,
      query?.trim(),
    );
    const page = this.page(rows, limit);
    const workspace = await this.workspaces.findById(workspaceId);
    return {
      items: page.items.map(({ id, displayName, email, workspace_owner }) => ({
        workspaceRole: workspace_owner.includes(workspaceId)
          ? 'owner'
          : 'member',
        joinedAt: workspace?.memberEvents?.find((event) => event.userId === id)
          ?.createdAt,
        id,
        displayName,
        email,
      })),
      nextCursor: page.nextCursor,
    };
  }

  async join(
    identity: AuthenticatedUserType,
    code: string,
  ): Promise<Workspace> {
    const actor = await this.users.current(identity);
    return this.unitOfWork.execute(async (tx) => {
      const workspace = required(
        await this.workspaces.findByJoinCode(code.trim().toUpperCase(), tx),
      );
      await this.workspaces.addMember(actor.id, workspace.id, tx);
      return workspace;
    });
  }

  async joinCode(
    identity: AuthenticatedUserType,
    workspaceId: string,
  ): Promise<Pick<Workspace, 'joinCode' | 'joinCodeExpiresAt' | 'version'>> {
    const actor = await this.users.current(identity);
    await this.assertOwner(actor.id, workspaceId);
    const workspace = required(await this.workspaces.findById(workspaceId));
    return {
      ...(workspace.joinCode ? { joinCode: workspace.joinCode } : {}),
      ...(workspace.joinCodeExpiresAt
        ? { joinCodeExpiresAt: workspace.joinCodeExpiresAt }
        : {}),
      version: workspace.version,
    };
  }

  async rotateJoinCode(
    identity: AuthenticatedUserType,
    workspaceId: string,
    expectedVersion: number,
    expiresAt?: string,
  ): Promise<Workspace> {
    const actor = await this.users.current(identity);
    const expiry = expiresAt
      ? new Date(expiresAt)
      : new Date(Date.now() + LIMITS.INVITATION_DAYS * 86_400_000);
    ensure(
      expiry.getTime() > Date.now() &&
        expiry.getTime() <=
          Date.now() + LIMITS.MAX_INVITATION_DAYS * 86_400_000,
      ApiErrorCode.VALIDATION,
      400,
    );
    return this.unitOfWork.execute(async (tx) => {
      await this.assertOwner(actor.id, workspaceId, tx);
      for (let attempt = 0; attempt < 3; attempt += 1) {
        try {
          const updated = await this.workspaces.rotateJoinCode(
            workspaceId,
            this.generateJoinCode(),
            expiry,
            expectedVersion,
            tx,
          );
          ensure(updated, ApiErrorCode.WORKSPACE_VERSION, 409);
          return updated;
        } catch (error: unknown) {
          if (attempt === 2 || !this.isDuplicateKey(error)) throw error;
        }
      }
      throw new Error(PersistenceErrorMessage.JOIN_CODE_ALLOCATION_FAILED);
    });
  }

  async clearJoinCode(
    identity: AuthenticatedUserType,
    workspaceId: string,
    expectedVersion: number,
  ): Promise<void> {
    const actor = await this.users.current(identity);
    await this.unitOfWork.execute(async (tx) => {
      await this.assertOwner(actor.id, workspaceId, tx);
      const updated = await this.workspaces.clearJoinCode(
        workspaceId,
        expectedVersion,
        tx,
      );
      ensure(updated, ApiErrorCode.WORKSPACE_VERSION, 409);
    });
  }

  async leave(
    identity: AuthenticatedUserType,
    workspaceId: string,
  ): Promise<void> {
    const actor = await this.users.current(identity);
    await this.unitOfWork.execute(async (tx) => {
      ensure(
        !(await this.workspaces.isOwner(actor.id, workspaceId, tx)),
        ApiErrorCode.OWNER_TRANSFER,
        409,
      );
      ensure(
        await this.workspaces.isMember(actor.id, workspaceId, tx),
        ApiErrorCode.NOT_FOUND,
        404,
      );
      await this.workspaces.removeMember(actor.id, workspaceId, tx);
    });
  }

  async removeMember(
    identity: AuthenticatedUserType,
    workspaceId: string,
    memberId: string,
  ): Promise<void> {
    const actor = await this.users.current(identity);
    await this.unitOfWork.execute(async (tx) => {
      await this.assertOwner(actor.id, workspaceId, tx);
      ensure(actor.id !== memberId, ApiErrorCode.OWNER_TRANSFER, 409);
      ensure(
        !(await this.workspaces.isOwner(memberId, workspaceId, tx)),
        ApiErrorCode.OWNER_TRANSFER,
        409,
      );
      await this.workspaces.removeMember(memberId, workspaceId, tx);
    });
  }

  async transfer(
    identity: AuthenticatedUserType,
    workspaceId: string,
    newOwnerId: string,
    expectedVersion: number,
  ): Promise<Workspace> {
    const actor = await this.users.current(identity);
    return this.unitOfWork.execute(async (tx) => {
      await this.assertOwner(actor.id, workspaceId, tx);
      ensure(actor.id !== newOwnerId, ApiErrorCode.VALIDATION, 400);
      ensure(
        await this.workspaces.isMember(newOwnerId, workspaceId, tx),
        ApiErrorCode.NOT_FOUND,
        404,
      );
      const updated = await this.workspaces.transferOwnership(
        actor.id,
        newOwnerId,
        workspaceId,
        expectedVersion,
        tx,
      );
      ensure(updated, ApiErrorCode.WORKSPACE_VERSION, 409);
      return updated;
    });
  }

  async createInvitation(
    identity: AuthenticatedUserType,
    workspaceId: string,
    email: string,
    expiresInDays: number,
  ): Promise<{ invitation: Omit<Invitation, 'tokenHash'>; token: string }> {
    const actor = await this.users.current(identity);
    const token = randomBytes(32).toString('base64url');
    const invitation = await this.unitOfWork.execute(async (tx) => {
      await this.assertOwner(actor.id, workspaceId, tx);
      return this.workspaces.createInvitation(
        {
          workspaceId,
          email: email.trim().toLowerCase(),
          tokenHash: this.hashToken(token),
          creator: actor.id,
          expiresAt: new Date(Date.now() + expiresInDays * 86_400_000),
        },
        tx,
      );
    });
    return { invitation: this.safeInvitation(invitation), token };
  }

  async listInvitations(
    identity: AuthenticatedUserType,
    workspaceId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<Page<Omit<Invitation, 'tokenHash'>>> {
    const actor = await this.users.current(identity);
    await this.assertOwner(actor.id, workspaceId);
    this.assertCursor(cursor);
    const rows = await this.workspaces.listInvitations(
      workspaceId,
      cursor,
      limit + 1,
    );
    const page = this.page(rows, limit);
    return {
      items: page.items.map((item) => this.safeInvitation(item)),
      nextCursor: page.nextCursor,
    };
  }

  async revokeInvitation(
    identity: AuthenticatedUserType,
    workspaceId: string,
    invitationId: string,
  ): Promise<void> {
    const actor = await this.users.current(identity);
    await this.unitOfWork.execute(async (tx) => {
      await this.assertOwner(actor.id, workspaceId, tx);
      const updated = await this.workspaces.setInvitationStatus(
        workspaceId,
        invitationId,
        InvitationStatus.PENDING,
        InvitationStatus.REVOKED,
        tx,
      );
      if (updated) {
        ensure(
          updated.workspaceId === workspaceId,
          ApiErrorCode.NOT_FOUND,
          404,
        );
      }
    });
  }

  async acceptInvitation(
    identity: AuthenticatedUserType,
    token: string,
  ): Promise<Workspace> {
    const actor = await this.users.current(identity);
    return this.unitOfWork.execute(async (tx) => {
      const invitation = required(
        await this.workspaces.findInvitationByHash(this.hashToken(token), tx),
      );
      ensure(
        invitation.status === InvitationStatus.PENDING &&
          invitation.expiresAt > new Date() &&
          invitation.email === actor.email.trim().toLowerCase(),
        ApiErrorCode.INVITE,
        409,
      );
      ensure(
        await this.workspaces.setInvitationStatus(
          invitation.workspaceId,
          invitation.id,
          InvitationStatus.PENDING,
          InvitationStatus.ACCEPTED,
          tx,
        ),
        ApiErrorCode.INVITE,
        409,
      );
      await this.workspaces.addMember(actor.id, invitation.workspaceId, tx);
      return required(
        await this.workspaces.findById(invitation.workspaceId, tx),
      );
    });
  }

  private async assertOwner(
    actorId: string,
    workspaceId: string,
    tx?: Parameters<WorkspacesRepository['isOwner']>[2],
  ): Promise<void> {
    this.assertId(workspaceId);
    ensure(
      await this.workspaces.isOwner(actorId, workspaceId, tx),
      ApiErrorCode.NOT_FOUND,
      404,
    );
  }

  private assertId(value: string): void {
    ensure(PATTERN.ID.test(value), ApiErrorCode.VALIDATION, 400);
  }

  private assertCursor(cursor?: string): void {
    if (cursor)
      ensure(PATTERN.ID.test(cursor), ApiErrorCode.INVALID_CURSOR, 400);
  }

  private page<T extends { id: string }>(rows: T[], limit: number): Page<T> {
    const hasMore = rows.length > limit;
    const items = hasMore ? rows.slice(0, limit) : rows;
    return {
      items,
      nextCursor: hasMore ? (items.at(-1)?.id ?? null) : null,
    };
  }

  private generateJoinCode(): string {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    const bytes = randomBytes(10);
    return Array.from(bytes, (value) => alphabet[value % alphabet.length]).join(
      '',
    );
  }

  private isDuplicateKey(error: unknown): boolean {
    return (
      typeof error === 'object' &&
      error !== null &&
      'code' in error &&
      error.code === 11_000
    );
  }

  private hashToken(value: string): string {
    return createHash('sha256').update(value).digest('hex');
  }

  private safeInvitation(
    invitation: Invitation,
  ): Omit<Invitation, 'tokenHash'> {
    return {
      id: invitation.id,
      workspaceId: invitation.workspaceId,
      email: invitation.email,
      creator: invitation.creator,
      status: invitation.status,
      expiresAt: invitation.expiresAt,
      createdAt: invitation.createdAt,
    };
  }
}
