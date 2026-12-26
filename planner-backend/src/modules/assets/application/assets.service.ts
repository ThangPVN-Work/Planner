import { randomBytes } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectModel } from '@nestjs/mongoose';
import type { Model } from 'mongoose';
import { Types } from 'mongoose';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import { ENV } from '../../../common/constants/environment.constants.js';
import { INJECTION_TOKENS } from '../../../common/constants/injection-tokens.constants.js';
import {
  MIME_TYPES,
  PATTERN,
} from '../../../common/domain/planner.constants.js';
import {
  ApiErrorCode,
  TaskStatus,
  UserStatus,
} from '../../../common/domain/planner.enum.js';
import { ensure, required } from '../../../common/domain/planner-error.js';
import type { Asset, Page } from '../../../common/domain/planner.types.js';
import {
  MODEL_NAMES,
  type AssetDb,
  type TaskDb,
  type UserDb,
} from '../../../infrastructure/database/planner.schemas.js';
import { UsersService } from '../../users/application/users.service.js';
import type { AssetStorage, UploadIntentStore } from '../domain/assets.port.js';

@Injectable()
export class AssetsService {
  private readonly ttlSeconds: number;

  constructor(
    private readonly usersService: UsersService,
    @InjectModel(MODEL_NAMES.USER) private readonly users: Model<UserDb>,
    @InjectModel(MODEL_NAMES.TASK) private readonly tasks: Model<TaskDb>,
    @InjectModel(MODEL_NAMES.ASSET) private readonly assets: Model<AssetDb>,
    @Inject(INJECTION_TOKENS.ASSET_STORAGE)
    private readonly storage: AssetStorage,
    @Inject(INJECTION_TOKENS.UPLOAD_INTENT_STORE)
    private readonly intents: UploadIntentStore,
    config: ConfigService,
  ) {
    this.ttlSeconds = config.getOrThrow<number>(
      ENV.R2_PRESIGNED_URL_TTL_SECONDS,
    );
  }

  async createIntent(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    input: { fileName: string; mimeType: string; byteSize: number },
  ): Promise<{
    assetId: string;
    uploadUrl: string;
    uploadToken: string;
    expiresAt: string;
  }> {
    const actor = await this.usersService.current(identity);
    await this.assertEditable(actor.id, workspaceId, taskId);
    ensure(
      Object.values(MIME_TYPES).includes(input.mimeType as never),
      ApiErrorCode.EVIDENCE,
      422,
    );
    const assetId = new Types.ObjectId().toHexString();
    const uploadToken = randomBytes(32).toString('base64url');
    const nonce = randomBytes(16).toString('hex');
    const stagingKey = `planner/staging/${taskId}/${nonce}`;
    const finalKey = `planner/assets/${taskId}/${assetId}`;
    const expiresAt = new Date(
      Date.now() + this.ttlSeconds * 1000,
    ).toISOString();
    const uploadUrl = await this.storage.createUploadUrl(
      stagingKey,
      input.mimeType,
      this.ttlSeconds,
    );
    await this.intents.put(
      {
        token: uploadToken,
        assetId,
        actorId: actor.id,
        taskId,
        stagingKey,
        finalKey,
        fileName: input.fileName.trim(),
        mimeType: input.mimeType,
        byteSize: input.byteSize,
        expiresAt,
      },
      this.ttlSeconds,
    );
    return { assetId, uploadUrl, uploadToken, expiresAt };
  }

  async complete(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    uploadToken: string,
  ): Promise<Asset> {
    const actor = await this.usersService.current(identity);
    const intent = required(await this.intents.get(uploadToken));
    ensure(
      intent.actorId === actor.id && intent.taskId === taskId,
      ApiErrorCode.FORBIDDEN,
      403,
    );
    await this.assertEditable(actor.id, workspaceId, taskId);
    const existing = await this.assets.findById(intent.assetId).lean().exec();
    if (existing) return this.toDomain(existing);
    await this.storage.verifyAndFinalize(
      intent.stagingKey,
      intent.finalKey,
      intent.mimeType,
      intent.byteSize,
    );
    try {
      const created = await this.assets.create({
        _id: intent.assetId,
        taskId,
        creator: actor.id,
        objectKey: intent.finalKey,
        fileName: intent.fileName,
        mimeType: intent.mimeType,
        byteSize: intent.byteSize,
      });
      await this.intents.remove(uploadToken);
      return this.toDomain(created.toObject());
    } catch (error: unknown) {
      await this.storage.remove(intent.finalKey).catch(() => undefined);
      throw error;
    }
  }

  async list(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<Page<Asset>> {
    const actor = await this.usersService.current(identity);
    await this.assertMember(actor.id, workspaceId, taskId);
    if (cursor)
      ensure(PATTERN.ID.test(cursor), ApiErrorCode.INVALID_CURSOR, 400);
    const filter: Record<string, unknown> = { taskId };
    if (cursor) filter._id = { $lt: new Types.ObjectId(cursor) };
    const rows = await this.assets
      .find(filter)
      .sort({ _id: -1 })
      .limit(limit + 1)
      .lean()
      .exec();
    const items = rows.slice(0, limit).map((row) => this.toDomain(row));
    return {
      items,
      nextCursor: rows.length > limit ? (items.at(-1)?.id ?? null) : null,
    };
  }

  async downloadUrl(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    assetId: string,
  ): Promise<{ url: string; expiresAt: string }> {
    const actor = await this.usersService.current(identity);
    await this.assertMember(actor.id, workspaceId, taskId);
    const asset = required(
      await this.assets.findOne({ _id: assetId, taskId }).lean().exec(),
    );
    return {
      url: await this.storage.createDownloadUrl(
        asset.objectKey,
        this.ttlSeconds,
      ),
      expiresAt: new Date(Date.now() + this.ttlSeconds * 1000).toISOString(),
    };
  }

  async assertBelongsToTask(assetId: string, taskId: string): Promise<void> {
    ensure(
      PATTERN.ID.test(assetId) &&
        Boolean(await this.assets.exists({ _id: assetId, taskId })),
      ApiErrorCode.EVIDENCE,
      422,
    );
  }

  private async assertEditable(
    actorId: string,
    workspaceId: string,
    taskId: string,
  ): Promise<void> {
    await this.assertMember(actorId, workspaceId, taskId);
    const task = required(
      await this.tasks.findOne({ _id: taskId, workspaceId }).lean().exec(),
    );
    ensure(
      task.status === TaskStatus.TODO || task.status === TaskStatus.IN_PROGRESS,
      ApiErrorCode.TRANSITION,
      409,
    );
  }

  private async assertMember(
    actorId: string,
    workspaceId: string,
    taskId: string,
  ): Promise<void> {
    const [member, task] = await Promise.all([
      this.users.exists({
        _id: actorId,
        status: UserStatus.ACTIVE,
        workspace_member: workspaceId,
      }),
      this.tasks.exists({ _id: taskId, workspaceId }),
    ]);
    ensure(member && task, ApiErrorCode.NOT_FOUND, 404);
  }

  private toDomain(row: AssetDb): Asset {
    return {
      id: row._id.toHexString(),
      taskId: row.taskId.toHexString(),
      creator: row.creator.toHexString(),
      objectKey: row.objectKey,
      fileName: row.fileName,
      mimeType: row.mimeType,
      byteSize: row.byteSize,
      createdAt: row.createdAt,
    };
  }
}
