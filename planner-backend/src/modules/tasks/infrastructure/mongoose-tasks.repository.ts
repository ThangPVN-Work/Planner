import { PersistenceErrorMessage } from '../../../common/constants/error-messages.constants.js';
import type { ImportJob, NotificationItem } from '../domain/task-tools.js';
import type { ImportJobDb } from '../../../infrastructure/database/planner.schemas.js';
import type { TopicDetails } from '../../../common/domain/planner.types.js';
import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import type { FilterQuery, Model } from 'mongoose';
import { Types } from 'mongoose';
import {
  TaskStatus,
  SummaryText,
  UpdateType,
  UserStatus,
} from '../../../common/domain/planner.enum.js';

import type {
  Evidence,
  Task,
  TaskReview,
  TaskUpdate,
  Topic,
} from '../../../common/domain/planner.types.js';
import {
  MODEL_NAMES,
  type ReviewDb,
  type TaskDb,
  type TopicDb,
  type UpdateDb,
  type UserDb,
  type WorkspaceDb,
} from '../../../infrastructure/database/planner.schemas.js';
import type {
  TaskListFilter,
  TaskPatch,
  TasksRepository,
} from '../domain/tasks.repository.js';

@Injectable()
export class MongooseTasksRepository implements TasksRepository {
  constructor(
    @InjectModel(MODEL_NAMES.IMPORT_JOB)
    private readonly jobs: Model<ImportJobDb>,
    @InjectModel(MODEL_NAMES.USER) private readonly users: Model<UserDb>,
    @InjectModel(MODEL_NAMES.WORKSPACE)
    private readonly workspaces: Model<WorkspaceDb>,
    @InjectModel(MODEL_NAMES.TOPIC) private readonly topics: Model<TopicDb>,
    @InjectModel(MODEL_NAMES.TASK) private readonly tasks: Model<TaskDb>,
    @InjectModel(MODEL_NAMES.UPDATE) private readonly updates: Model<UpdateDb>,
    @InjectModel(MODEL_NAMES.REVIEW) private readonly reviews: Model<ReviewDb>,
  ) {}

  private jobToDomain(row: ImportJobDb): ImportJob {
    return {
      id: row._id.toHexString(),
      workspaceId: row.workspaceId.toHexString(),
      creator: row.creator.toHexString(),
      fileName: row.fileName,
      sheet: row.sheet,
      mapping: row.mapping,
      rows: row.rows,
      version: row.version,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    };
  }
  async listImportJobs(workspace: string): Promise<ImportJob[]> {
    const rows = await this.jobs
      .find({ workspaceId: workspace })
      .sort({ _id: -1 })
      .limit(100)
      .lean()
      .exec();
    return rows.map((row) => this.jobToDomain(row));
  }
  async findImportJob(
    workspace: string,
    id: string,
  ): Promise<ImportJob | null> {
    const row = await this.jobs
      .findOne({ _id: id, workspaceId: workspace })
      .lean()
      .exec();
    return row ? this.jobToDomain(row) : null;
  }
  async saveImportJob(
    workspace: string,
    id: string,
    creator: string,
    input: Pick<ImportJob, 'fileName' | 'sheet' | 'mapping' | 'rows'>,
    expectedVersion: number,
  ): Promise<ImportJob | null> {
    const actual = await this.tasks
      .find({
        _id: { $in: input.rows.map((row) => row.id) },
        workspaceId: workspace,
        importBatch: id,
      })
      .select('_id')
      .lean()
      .exec();
    const saved = new Set(actual.map((row) => row._id.toHexString()));
    const value = {
      ...input,
      rows: input.rows.map((row) => ({
        ...row,
        saved: saved.has(row.id),
        ...(saved.has(row.id) ? { failure: undefined } : {}),
      })),
    };
    if (expectedVersion === 0) {
      if (await this.jobs.exists({ _id: id })) return null;
      try {
        const row = await this.jobs.create({
          _id: id,
          workspaceId: workspace,
          creator,
          ...value,
          version: 1,
        });
        return this.jobToDomain(row.toObject());
      } catch (error) {
        if (
          error &&
          typeof error === 'object' &&
          'code' in error &&
          error.code === 11000
        )
          return null;
        throw error;
      }
    }
    const row = await this.jobs
      .findOneAndUpdate(
        { _id: id, workspaceId: workspace, version: expectedVersion },
        { $set: value, $inc: { version: 1 } },
        { new: true },
      )
      .lean()
      .exec();
    return row ? this.jobToDomain(row) : null;
  }
  async notifications(
    workspace: string,
    user: string,
    owner: boolean,
  ): Promise<NotificationItem[]> {
    return this.feed(workspace, user, owner, false);
  }
  async reviewHistory(
    workspace: string,
    user: string,
    owner: boolean,
  ): Promise<NotificationItem[]> {
    return this.feed(workspace, user, owner, true);
  }
  private async feed(
    workspace: string,
    user: string,
    owner: boolean,
    history: boolean,
  ): Promise<NotificationItem[]> {
    const tasks = await this.tasks
      .find({
        workspaceId: workspace,
        ...(owner ? {} : { $or: [{ assignee: user }, { mentions: user }] }),
      })
      .select('_id key title dueAt status creator')
      .lean()
      .exec();
    const byId = new Map(tasks.map((task) => [task._id.toHexString(), task]));
    const actor = await this.users
      .findById(user)
      .select('notificationReads')
      .lean()
      .exec();
    const read = actor?.notificationReads?.[workspace];
    const rows = await this.updates
      .find({
        taskId: { $in: tasks.map((t) => t._id) },
        ...(history
          ? {
              update_type: {
                $in: [
                  UpdateType.APPROVED,
                  UpdateType.CHANGES_REQUESTED,
                  UpdateType.REOPENED,
                  UpdateType.REJECTED,
                  UpdateType.CANCELLED,
                ],
              },
            }
          : { task_updater: { $ne: user } }),
      })
      .sort({ _id: -1 })
      .limit(200)
      .lean()
      .exec();
    const items: NotificationItem[] = rows.map((row) => ({
      id: row._id.toHexString(),
      taskId: row.taskId.toHexString(),
      key: byId.get(row.taskId.toHexString())!.key,
      title: byId.get(row.taskId.toHexString())!.title,
      actor: row.task_updater.toHexString(),
      type: row.update_type,
      summary: row.summary,
      createdAt: row.createdAt,
      read:
        !!read &&
        ((!!read.allBefore && row.createdAt <= new Date(read.allBefore)) ||
          read.ids.includes(row._id.toHexString())),
    }));
    if (history) return items;
    const wasRead = (id: string, date: Date) =>
      !!read &&
      ((!!read.allBefore && date <= new Date(read.allBefore)) ||
        read.ids.includes(id));
    for (const task of tasks.filter(
      (t) =>
        [TaskStatus.TODO, TaskStatus.IN_PROGRESS].includes(t.status) &&
        t.dueAt < new Date(),
    )) {
      const id = task._id.toHexString();
      items.push({
        id,
        taskId: id,
        key: task.key,
        title: task.title,
        actor: task.creator.toHexString(),
        type: 'overdue',
        summary: SummaryText.OVERDUE,
        createdAt: task.dueAt,
        read: wasRead(id, task.dueAt),
      });
    }
    const space = await this.workspaces
      .findById(workspace)
      .select('name memberEvents')
      .lean()
      .exec();
    for (const event of space?.memberEvents ?? []) {
      if (event.userId === user) continue;
      items.push({
        id: event.id,
        taskId: '',
        key: space!.name,
        title: SummaryText.MEMBER_JOINED_TITLE,
        actor: event.userId,
        type: 'member_joined',
        summary: SummaryText.MEMBER_JOINED_DESCRIPTION,
        createdAt: event.createdAt,
        read: wasRead(event.id, event.createdAt),
      });
    }
    return items
      .sort((a, b) => b.createdAt.getTime() - a.createdAt.getTime())
      .slice(0, 200);
  }
  async markNotificationsRead(
    workspace: string,
    user: string,
    id?: string,
  ): Promise<void> {
    if (id) {
      await this.users.updateOne(
        { _id: user },
        { $addToSet: { ['notificationReads.' + workspace + '.ids']: id } },
      );
    } else {
      await this.users.updateOne(
        { _id: user },
        {
          $set: {
            ['notificationReads.' + workspace]: {
              allBefore: new Date(),
              ids: [],
            },
          },
        },
      );
    }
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

  async isReviewer(userId: string, workspaceId: string): Promise<boolean> {
    if (await this.isOwner(userId, workspaceId)) return true;
    const isMember = await this.users.exists({
      _id: userId,
      status: UserStatus.ACTIVE,
      workspace_member: workspaceId,
    });
    if (!isMember) return false;
    return Boolean(
      await this.workspaces.exists({
        _id: workspaceId,
        reviewerIds: new Types.ObjectId(userId),
      }),
    );
  }

  async areActiveMembers(
    userIds: string[],
    workspaceId: string,
  ): Promise<boolean> {
    const unique = [...new Set(userIds)];
    if (unique.length === 0) return true;
    const count = await this.users.countDocuments({
      _id: { $in: unique },
      status: UserStatus.ACTIVE,
      workspace_member: workspaceId,
    });
    return count === unique.length;
  }

  async createTopic(
    workspaceId: string,
    title: string,
    creator: string,
    _tx: unknown,
    details: TopicDetails = {},
  ): Promise<Topic> {
    const last = await this.topics
      .findOne({ workspaceId })
      .sort({ position: -1 })

      .lean()
      .exec();
    const position = last ? Number(last.position.toString()) + 1024 : 1024;
    const [created] = await this.topics.create([
      {
        workspaceId,
        title,
        creator,
        ...details,
        position: position.toString(),
      },
    ]);
    if (!created) throw new Error(PersistenceErrorMessage.TOPIC_INSERT_FAILED);
    return this.topicToDomain(created.toObject());
  }

  async listTopics(
    workspaceId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<Topic[]> {
    const filter: FilterQuery<TopicDb> = {
      workspaceId: new Types.ObjectId(workspaceId),
    };
    if (cursor) filter._id = { $gt: new Types.ObjectId(cursor) };
    const rows = await this.topics
      .find(filter)
      .sort({ position: 1, _id: 1 })
      .limit(limit)
      .lean()
      .exec();
    return rows.map((row) => this.topicToDomain(row));
  }

  async updateTopic(
    workspaceId: string,
    topicId: string,
    title: string,
    expectedWorkspaceVersion: number,
    _tx: unknown,
    details: TopicDetails = {},
  ): Promise<Topic | null> {
    const guard = await this.workspaces.updateOne(
      { _id: workspaceId, version: expectedWorkspaceVersion },
      { $inc: { version: 1 } },
    );
    if (guard.modifiedCount !== 1) return null;
    const topic = await this.topics
      .findOneAndUpdate(
        { _id: topicId, workspaceId },
        { $set: { title, ...details } },
        { new: true },
      )
      .lean()
      .exec();
    return topic ? this.topicToDomain(topic) : null;
  }

  async topicExists(workspaceId: string, topicId: string): Promise<boolean> {
    return Boolean(await this.topics.exists({ _id: topicId, workspaceId }));
  }

  async createTask(
    input: Parameters<TasksRepository['createTask']>[0],
  ): Promise<Task> {
    const workspace = await this.workspaces
      .findOneAndUpdate(
        { _id: input.workspaceId },
        { $inc: { nextTaskNumber: 1, version: 1 } },
        { new: false },
      )
      .lean()
      .exec();
    if (!workspace)
      throw new Error(PersistenceErrorMessage.WORKSPACE_KEY_ALLOCATION_FAILED);
    const taskId = input.id
      ? new Types.ObjectId(input.id)
      : new Types.ObjectId();
    const key = `${workspace.taskPrefix}-${workspace.nextTaskNumber}`;
    const last = await this.tasks
      .findOne({ workspaceId: input.workspaceId, topicId: input.topicId })
      .sort({ position: -1 })

      .lean()
      .exec();
    const position = last ? Number(last.position.toString()) + 1024 : 1024;
    const status =
      input.initialProgress === undefined
        ? TaskStatus.TODO
        : TaskStatus.IN_PROGRESS;
    const progress = input.initialProgress ?? 0;
    const event = new this.updates({
      taskId,
      task_updater: input.creator,
      update_type: UpdateType.CREATED,
      status,
      progress,
      summary: 'Task created',
      taskVersion: 1,
      mentions: input.mentions,
      createdAt: new Date(),
    });
    await event.validate();
    const [created] = await this.tasks.create([
      {
        _id: taskId,
        workspaceId: input.workspaceId,
        ...(input.topicId ? { topicId: input.topicId } : {}),
        key,
        title: input.title,
        description: input.description,
        creator: input.creator,
        assignee: input.assignee,
        mentions: input.mentions,
        status,
        progress,
        startAt: input.startAt,
        priority: input.priority,
        labels: input.labels,
        externalId: input.externalId,
        importBatch: input.importBatch,
        pendingHistory: { update: event.toObject() },
        dueAt: input.dueAt,
        position: position.toString(),
        version: 1,
      },
    ]);
    if (!created) throw new Error(PersistenceErrorMessage.TASK_INSERT_FAILED);
    await this.flushHistory(created.toObject());
    return this.taskToDomain(created.toObject());
  }

  async findTask(workspaceId: string, taskId: string): Promise<Task | null> {
    const row = await this.tasks
      .findOne({ _id: taskId, workspaceId })

      .lean()
      .exec();
    if (row?.pendingHistory) await this.flushHistory(row);
    return row ? this.taskToDomain(row) : null;
  }

  async findTaskByKey(workspaceId: string, key: string): Promise<Task | null> {
    const row = await this.tasks
      .findOne({ workspaceId, key: key.toUpperCase() })
      .lean()
      .exec();
    return row ? this.taskToDomain(row) : null;
  }

  async listTasks(
    workspaceId: string,
    filter: TaskListFilter,
    cursor: string | undefined,
    limit: number,
    now: Date,
  ): Promise<Task[]> {
    const query: FilterQuery<TaskDb> = {
      workspaceId: new Types.ObjectId(workspaceId),
    };
    if (cursor) query._id = { $lt: new Types.ObjectId(cursor) };
    if (filter.status?.length) query.status = { $in: filter.status };
    if (filter.topicId) query.topicId = new Types.ObjectId(filter.topicId);
    if (filter.standalone) query.topicId = { $exists: false };
    if (filter.assignee) query.assignee = new Types.ObjectId(filter.assignee);
    if (filter.creator) query.creator = new Types.ObjectId(filter.creator);
    if (filter.overdue) {
      query.dueAt = { $lt: now };
      query.status = { $in: [TaskStatus.TODO, TaskStatus.IN_PROGRESS] };
    }
    if (filter.q) {
      const escaped = filter.q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
      query.$or = [
        { key: filter.q.toUpperCase() },
        { title: { $regex: escaped, $options: 'i' } },
      ];
    }
    const rows = await this.tasks
      .find(query)
      .sort({ _id: -1 })
      .limit(limit)
      .lean()
      .exec();
    return rows.map((row) => this.taskToDomain(row));
  }

  async positionForMove(
    workspace: string,
    taskId: string,
    topicId: string | undefined,
    beforeId?: string,
    afterId?: string,
  ): Promise<string | null> {
    let siblings = await this.tasks
      .find({
        workspaceId: workspace,
        _id: { $ne: taskId },
        ...(topicId ? { topicId } : { topicId: { $exists: false } }),
      })
      .sort({ position: 1, _id: 1 })
      .select('_id position')
      .lean()
      .exec();
    let target = beforeId
      ? siblings.findIndex((row) => row._id.toHexString() === beforeId)
      : afterId
        ? siblings.findIndex((row) => row._id.toHexString() === afterId) + 1
        : siblings.length;
    if ((beforeId && target < 0) || (afterId && target === 0)) {
      siblings = await this.tasks
        .find({
          workspaceId: workspace,
          _id: { $ne: taskId },
        })
        .sort({ position: 1, _id: 1 })
        .select('_id position')
        .lean()
        .exec();
      target = beforeId
        ? siblings.findIndex((row) => row._id.toHexString() === beforeId)
        : afterId
          ? siblings.findIndex((row) => row._id.toHexString() === afterId) + 1
          : siblings.length;
    }
    if ((beforeId && target < 0) || (afterId && target === 0)) return null;
    const values = siblings.map((row) => Number(row.position.toString()));
    let lo = target > 0 ? values[target - 1]! : 0,
      hi = target < values.length ? values[target]! : lo + 2048;
    if (hi - lo < 0.000001) {
      await this.tasks.bulkWrite(
        siblings.map((row, index) => ({
          updateOne: {
            filter: { _id: row._id },
            update: {
              $set: {
                position: Types.Decimal128.fromString(
                  String((index + 1) * 1024),
                ),
              },
            },
            timestamps: false,
          },
        })),
      );
      lo = target * 1024;
      hi = (target + 1) * 1024;
    }
    return String((lo + hi) / 2);
  }

  async commitCommand(
    input: Parameters<TasksRepository['commitCommand']>[0],
  ): Promise<{ task: Task; update: TaskUpdate; review?: TaskReview } | null> {
    const { previous, patch, event } = input;
    const createdAt = new Date();
    const review = input.review
      ? new this.reviews({ ...input.review, taskId: previous.id, createdAt })
      : undefined;
    const entry = new this.updates({
      taskId: previous.id,
      task_updater: event.actorId,
      update_type: event.type,
      status: patch.status ?? previous.status,
      progress: patch.progress ?? previous.progress,
      summary: event.summary,
      taskVersion: previous.version + 1,
      mentions: patch.mentions ?? previous.mentions,
      evidence: event.evidence,
      snapshot: event.snapshot,
      createdAt,
      changes: {
        ...event.changes,
        previousProgress: previous.progress,
        ...(review ? { reviewId: review.id as string } : {}),
      },
    });
    await entry.validate();
    await review?.validate();
    const pendingHistory = {
      update: entry.toObject(),
      ...(review ? { review: review.toObject() } : {}),
    };
    const set = this.toTaskSet(patch);
    if (input.setCurrentUpdate) set.currentUpdateId = entry._id;
    if (patch.reopenRequest) set.reopenRequest = patch.reopenRequest;
    const unset: Record<string, number> = {};
    if (patch.standalone) unset.topicId = 1;
    if (patch.reopenRequest === null) unset.reopenRequest = 1;
    const row = await this.tasks
      .findOneAndUpdate(
        {
          _id: input.taskId,
          workspaceId: input.workspaceId,
          version: input.expectedVersion,
          pendingHistory: { $exists: false },
        },
        {
          $set: { ...set, pendingHistory },
          $inc: { version: 1 },
          $unset: unset,
        },
        { new: true },
      )
      .lean()
      .exec();
    if (!row) return null;
    await this.flushHistory(row);
    return {
      task: this.taskToDomain(row),
      update: this.updateToDomain(pendingHistory.update),
      ...(pendingHistory.review
        ? { review: this.reviewToDomain(pendingHistory.review) }
        : {}),
    };
  }

  // The version and its log are saved in one atomic document update. Replay
  // pending entries by immutable ID after a process stop or partial write.
  async onModuleInit(): Promise<void> {
    for await (const row of this.tasks
      .find({ pendingHistory: { $exists: true } })
      .lean()
      .cursor()) {
      await this.flushHistory(row);
    }
  }

  private async flushHistory(row: TaskDb): Promise<void> {
    if (!row.pendingHistory) return;
    const { update, review } = row.pendingHistory;
    if (review)
      await this.reviews.updateOne(
        { _id: review._id },
        { $setOnInsert: review },
        { upsert: true, timestamps: false },
      );
    await this.updates.updateOne(
      { _id: update._id },
      { $setOnInsert: update },
      { upsert: true, timestamps: false },
    );
    await this.tasks.updateOne(
      {
        _id: row._id,
        version: row.version,
        'pendingHistory.update._id': update._id,
      },
      { $unset: { pendingHistory: 1 } },
      { timestamps: false },
    );
  }

  async findUpdate(
    taskId: string,
    updateId: string,
  ): Promise<TaskUpdate | null> {
    const row = await this.updates
      .findOne({ _id: updateId, taskId })
      .lean()
      .exec();
    return row ? this.updateToDomain(row) : null;
  }

  async listUpdates(
    taskId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<TaskUpdate[]> {
    const filter: FilterQuery<UpdateDb> = {
      taskId: new Types.ObjectId(taskId),
    };
    if (cursor) filter.taskVersion = { $gt: Number(cursor) };
    const rows = await this.updates
      .find(filter)
      .sort({ taskVersion: 1 })
      .limit(limit)
      .lean()
      .exec();
    return rows.map((row) => this.updateToDomain(row));
  }

  async listReviews(
    taskId: string,
    updateId: string | undefined,
    cursor: string | undefined,
    limit: number,
  ): Promise<TaskReview[]> {
    const filter: FilterQuery<ReviewDb> = {
      taskId: new Types.ObjectId(taskId),
    };
    if (updateId) filter.updateId = new Types.ObjectId(updateId);
    if (cursor) filter._id = { $gt: new Types.ObjectId(cursor) };
    const rows = await this.reviews
      .find(filter)
      .sort({ _id: 1 })
      .limit(limit)
      .lean()
      .exec();
    return rows.map((row) => this.reviewToDomain(row));
  }

  private toTaskSet(patch: TaskPatch): Record<string, unknown> {
    const result: Record<string, unknown> = {};
    if (patch.startAt) result.startAt = patch.startAt;
    if (patch.priority) result.priority = patch.priority;
    if (patch.labels) result.labels = patch.labels;
    if (patch.title !== undefined) result.title = patch.title;
    if (patch.description !== undefined) result.description = patch.description;
    if (patch.assignee !== undefined) result.assignee = patch.assignee;
    if (patch.mentions !== undefined) result.mentions = patch.mentions;
    if (patch.topicId !== undefined) result.topicId = patch.topicId;
    if (patch.position !== undefined) result.position = patch.position;
    if (patch.dueAt !== undefined) result.dueAt = patch.dueAt;
    if (patch.status !== undefined) result.status = patch.status;
    if (patch.progress !== undefined) result.progress = patch.progress;
    return result;
  }

  private taskToDomain(row: TaskDb): Task {
    return {
      id: row._id.toHexString(),
      workspaceId: row.workspaceId.toHexString(),
      ...(row.topicId ? { topicId: row.topicId.toHexString() } : {}),
      key: row.key,
      startAt: row.startAt,
      priority: row.priority,
      labels: row.labels,
      reopenRequest: row.reopenRequest,
      importBatch: row.importBatch,
      externalId: row.externalId,
      title: row.title,
      description: row.description as Task['description'],
      creator: row.creator.toHexString(),
      assignee: row.assignee.map((id) => id.toHexString()),
      mentions: row.mentions.map((id) => id.toHexString()),
      status: row.status,
      progress: row.progress,
      dueAt: row.dueAt,
      position: row.position.toString(),
      version: row.version,
      ...(row.currentUpdateId
        ? { currentUpdateId: row.currentUpdateId.toHexString() }
        : {}),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    };
  }

  private topicToDomain(row: TopicDb): Topic {
    return {
      description: row.description ?? '',
      color: row.color ?? 'teal',
      id: row._id.toHexString(),
      workspaceId: row.workspaceId.toHexString(),
      title: row.title,
      position: row.position.toString(),
      creator: row.creator.toHexString(),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    };
  }

  private updateToDomain(row: UpdateDb): TaskUpdate {
    return {
      id: row._id.toHexString(),
      taskId: row.taskId.toHexString(),
      task_updater: row.task_updater.toHexString(),
      update_type: row.update_type,
      status: row.status,
      progress: row.progress,
      summary: row.summary,
      taskVersion: row.taskVersion,
      mentions: row.mentions.map((id) => id.toHexString()),
      ...(row.evidence ? { evidence: row.evidence as Evidence[] } : {}),
      ...(row.snapshot
        ? { snapshot: row.snapshot as unknown as TaskUpdate['snapshot'] }
        : {}),
      ...(row.changes ? { changes: row.changes as TaskUpdate['changes'] } : {}),
      createdAt: row.createdAt,
    };
  }

  private reviewToDomain(row: ReviewDb): TaskReview {
    return {
      id: row._id.toHexString(),
      taskId: row.taskId.toHexString(),
      updateId: row.updateId.toHexString(),
      creator: row.creator.toHexString(),
      verdict: row.verdict,
      comment: row.comment,
      createdAt: row.createdAt,
    };
  }
}
