import { PersistenceErrorMessage } from '../../../common/constants/error-messages.constants.js';
import type { WorkspaceSettings } from '../../../common/domain/planner.types.js';
import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import type { Model } from 'mongoose';
import { Types } from 'mongoose';
import {
  InvitationStatus,
  UserStatus,
} from '../../../common/domain/planner.enum.js';
import type { TransactionContext } from '../../../common/domain/transaction-context.js';
import type {
  Invitation,
  User,
  Workspace,
} from '../../../common/domain/planner.types.js';
import {
  MODEL_NAMES,
  type InvitationDb,
  type UserDb,
  type WorkspaceDb,
} from '../../../infrastructure/database/planner.schemas.js';
import type { WorkspacesRepository } from '../domain/workspaces.repository.js';

@Injectable()
export class MongooseWorkspacesRepository implements WorkspacesRepository {
  constructor(
    @InjectModel(MODEL_NAMES.USER) private readonly users: Model<UserDb>,
    @InjectModel(MODEL_NAMES.WORKSPACE)
    private readonly workspaces: Model<WorkspaceDb>,
    @InjectModel(MODEL_NAMES.INVITATION)
    private readonly invitations: Model<InvitationDb>,
  ) {}

  async create(
    input: { name: string; taskPrefix: string; ownerId: string },
    tx: TransactionContext,
  ): Promise<Workspace> {
    const id = new Types.ObjectId();
    const [created] = await this.workspaces.create([
      {
        _id: id,
        name: input.name,
        taskPrefix: input.taskPrefix,
        nextTaskNumber: 1,
        memberEvents: [
          {
            id: new Types.ObjectId().toHexString(),
            userId: input.ownerId,
            createdAt: new Date(),
          },
        ],
        version: 1,
        repositories: [],
      },
    ]);
    tx.compensate(async () =>
      this.workspaces.deleteOne({ _id: id, version: 1 }),
    );
    const assigned = await this.users.updateOne(
      { _id: input.ownerId, status: UserStatus.ACTIVE },
      {
        $addToSet: {
          workspace_owner: id,
          workspace_member: id,
        },
      },
    );
    if (!assigned.matchedCount)
      throw new Error(PersistenceErrorMessage.MISSING_ACTIVE_OWNER);
    if (!created)
      throw new Error(PersistenceErrorMessage.WORKSPACE_INSERT_FAILED);
    return this.toDomain(created.toObject());
  }

  async findById(id: string): Promise<Workspace | null> {
    const workspace = await this.workspaces
      .findById(id)

      .lean()
      .exec();
    return workspace ? this.toDomain(workspace) : null;
  }

  async findByJoinCode(code: string): Promise<Workspace | null> {
    const workspace = await this.workspaces
      .findOne({ joinCode: code, joinCodeExpiresAt: { $gt: new Date() } })

      .lean()
      .exec();
    return workspace ? this.toDomain(workspace) : null;
  }

  async list(
    ids: string[],
    cursor: string | undefined,
    limit: number,
  ): Promise<Workspace[]> {
    const filter: Record<string, unknown> = {
      _id: { $in: ids.map((id) => new Types.ObjectId(id)) },
    };
    if (cursor) filter._id = { $in: ids, $lt: new Types.ObjectId(cursor) };
    const rows = await this.workspaces
      .find(filter)
      .sort({ _id: -1 })
      .limit(limit)
      .lean()
      .exec();
    return rows.map((row) => this.toDomain(row));
  }

  async isMember(userId: string, workspaceId: string): Promise<boolean> {
    return Boolean(
      await this.users.exists({
        _id: userId,
        status: UserStatus.ACTIVE,
        workspace_member: workspaceId,
      }),
    );
  }

  async isOwner(userId: string, workspaceId: string): Promise<boolean> {
    return Boolean(
      await this.users.exists({
        _id: userId,
        status: UserStatus.ACTIVE,
        workspace_owner: workspaceId,
      }),
    );
  }

  async listMembers(
    workspaceId: string,
    cursor: string | undefined,
    limit: number,
    query?: string,
  ): Promise<User[]> {
    const filter: Record<string, unknown> = {
      workspace_member: workspaceId,
      status: UserStatus.ACTIVE,
    };
    if (cursor) filter._id = { $gt: new Types.ObjectId(cursor) };
    if (query) {
      const escaped = query.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
      filter.$or = [
        { displayName: { $regex: escaped, $options: 'i' } },
        { email: { $regex: escaped, $options: 'i' } },
      ];
    }
    const rows = await this.users
      .find(filter)
      .sort({ _id: 1 })
      .limit(limit)
      .lean()
      .exec();
    return rows.map((row) => this.userToDomain(row));
  }

  async updateName(
    id: string,
    name: string,
    expectedVersion: number,
    _tx: unknown,
    settings: WorkspaceSettings = {},
  ): Promise<Workspace | null> {
    const { reviewerIds, ...rest } = settings;
    const patch: Record<string, unknown> = { name, ...rest };
    if (reviewerIds !== undefined) {
      patch.reviewerIds = reviewerIds.map((rid) => new Types.ObjectId(rid));
    }
    const row = await this.workspaces
      .findOneAndUpdate(
        { _id: id, version: expectedVersion },
        { $set: patch, $inc: { version: 1 } },
        { new: true },
      )
      .lean()
      .exec();
    return row ? this.toDomain(row) : null;
  }

  async rotateJoinCode(
    id: string,
    code: string,
    expiresAt: Date,
    expectedVersion: number,
  ): Promise<Workspace | null> {
    const row = await this.workspaces
      .findOneAndUpdate(
        { _id: id, version: expectedVersion },
        {
          $set: { joinCode: code, joinCodeExpiresAt: expiresAt },
          $inc: { version: 1 },
        },
        { new: true },
      )
      .lean()
      .exec();
    return row ? this.toDomain(row) : null;
  }

  async clearJoinCode(
    id: string,
    expectedVersion: number,
  ): Promise<Workspace | null> {
    const row = await this.workspaces
      .findOneAndUpdate(
        { _id: id, version: expectedVersion },
        {
          $unset: { joinCode: 1, joinCodeExpiresAt: 1 },
          $inc: { version: 1 },
        },
        { new: true },
      )
      .lean()
      .exec();
    return row ? this.toDomain(row) : null;
  }

  async addMember(userId: string, workspaceId: string): Promise<void> {
    const joined = await this.users.updateOne(
      { _id: userId, status: UserStatus.ACTIVE },
      { $addToSet: { workspace_member: workspaceId } },
    );
    if (!joined.matchedCount)
      throw new Error(PersistenceErrorMessage.MISSING_ACTIVE_MEMBER);
    if (joined.modifiedCount) {
      try {
        await this.workspaces.updateOne(
          { _id: workspaceId },
          {
            $push: {
              memberEvents: {
                $each: [
                  {
                    id: new Types.ObjectId().toHexString(),
                    userId,
                    createdAt: new Date(),
                  },
                ],
                $slice: -2000,
              },
            },
          },
        );
      } catch (error) {
        await this.users.updateOne(
          { _id: userId },
          { $pull: { workspace_member: new Types.ObjectId(workspaceId) } },
        );
        throw error;
      }
    }
  }

  async removeMember(userId: string, workspaceId: string): Promise<void> {
    await this.workspaces.updateOne(
      { _id: workspaceId },
      { $pull: { memberEvents: { userId } } },
    );
    await this.users.updateOne(
      { _id: userId },
      {
        $pull: {
          workspace_member: new Types.ObjectId(workspaceId),
          workspace_owner: new Types.ObjectId(workspaceId),
        },
      },
    );
  }

  async transferOwnership(
    previousOwnerId: string,
    newOwnerId: string,
    workspaceId: string,
    expectedVersion: number,
    tx: TransactionContext,
  ): Promise<Workspace | null> {
    const workspace = await this.workspaces
      .findOneAndUpdate(
        { _id: workspaceId, version: expectedVersion },
        { $inc: { version: 1 } },
        { new: true },
      )
      .lean()
      .exec();
    if (!workspace) return null;
    const promoted = await this.users.updateOne(
      {
        _id: newOwnerId,
        status: UserStatus.ACTIVE,
        workspace_member: workspaceId,
      },
      { $addToSet: { workspace_owner: workspaceId } },
    );
    if (!promoted.modifiedCount)
      throw new Error(PersistenceErrorMessage.OWNER_PROMOTION_FAILED);
    tx.compensate(async () =>
      this.users.updateOne(
        { _id: newOwnerId },
        { $pull: { workspace_owner: new Types.ObjectId(workspaceId) } },
      ),
    );
    const removed = await this.users.updateOne(
      { _id: previousOwnerId, workspace_owner: workspaceId },
      { $pull: { workspace_owner: new Types.ObjectId(workspaceId) } },
    );
    if (!removed.modifiedCount)
      throw new Error(PersistenceErrorMessage.OWNER_TRANSFER_FAILED);
    return this.toDomain(workspace);
  }

  async createInvitation(input: {
    workspaceId: string;
    email: string;
    tokenHash: string;
    creator: string;
    expiresAt: Date;
  }): Promise<Invitation> {
    await this.invitations.updateMany(
      {
        workspaceId: input.workspaceId,
        email: input.email,
        status: InvitationStatus.PENDING,
        expiresAt: { $lte: new Date() },
      },
      { $set: { status: InvitationStatus.EXPIRED } },
    );
    const [created] = await this.invitations.create([
      { ...input, status: InvitationStatus.PENDING },
    ]);
    if (!created)
      throw new Error(PersistenceErrorMessage.INVITATION_INSERT_FAILED);
    return this.invitationToDomain(created.toObject());
  }

  async listInvitations(
    workspaceId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<Invitation[]> {
    const filter: Record<string, unknown> = { workspaceId };
    if (cursor) filter._id = { $lt: new Types.ObjectId(cursor) };
    const rows = await this.invitations
      .find(filter)
      .sort({ _id: -1 })
      .limit(limit)
      .lean()
      .exec();
    return rows.map((row) => this.invitationToDomain(row));
  }

  async findInvitationByHash(tokenHash: string): Promise<Invitation | null> {
    const row = await this.invitations
      .findOne({ tokenHash })

      .lean()
      .exec();
    return row ? this.invitationToDomain(row) : null;
  }

  async setInvitationStatus(
    workspaceId: string,
    invitationId: string,
    expectedStatus: InvitationStatus,
    status: InvitationStatus,
    tx: TransactionContext,
  ): Promise<Invitation | null> {
    const row = await this.invitations
      .findOneAndUpdate(
        { _id: invitationId, workspaceId, status: expectedStatus },
        { $set: { status } },
        { new: true },
      )
      .lean()
      .exec();
    if (row)
      tx.compensate(async () =>
        this.invitations.updateOne(
          { _id: invitationId, workspaceId, status },
          { $set: { status: expectedStatus } },
        ),
      );
    return row ? this.invitationToDomain(row) : null;
  }

  private toDomain(workspace: WorkspaceDb): Workspace {
    return {
      id: workspace._id.toHexString(),
      name: workspace.name,
      memberEvents: workspace.memberEvents ?? [],
      description: workspace.description ?? '',
      timezone: workspace.timezone ?? 'Asia/Ho_Chi_Minh',
      weekStartsOn: workspace.weekStartsOn ?? 1,
      labels: workspace.labels ?? [],
      reviewerIds: (workspace.reviewerIds ?? []).map((id) => id.toHexString()),
      taskPrefix: workspace.taskPrefix,
      ...(workspace.joinCode ? { joinCode: workspace.joinCode } : {}),
      ...(workspace.joinCodeExpiresAt
        ? { joinCodeExpiresAt: workspace.joinCodeExpiresAt }
        : {}),
      nextTaskNumber: workspace.nextTaskNumber,
      version: workspace.version,
      repositories: workspace.repositories,
      createdAt: workspace.createdAt,
      updatedAt: workspace.updatedAt,
    };
  }

  private userToDomain(user: UserDb): User {
    return {
      id: user._id.toHexString(),
      firebaseUid: user.firebaseUid,
      email: user.email,
      displayName: user.displayName,
      role: user.role,
      status: user.status,
      workspace_owner: user.workspace_owner.map((id) => id.toHexString()),
      workspace_member: user.workspace_member.map((id) => id.toHexString()),
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    };
  }

  private invitationToDomain(row: InvitationDb): Invitation {
    return {
      id: row._id.toHexString(),
      workspaceId: row.workspaceId.toHexString(),
      email: row.email,
      tokenHash: row.tokenHash,
      creator: row.creator.toHexString(),
      status: row.status,
      expiresAt: row.expiresAt,
      createdAt: row.createdAt,
    };
  }
}
