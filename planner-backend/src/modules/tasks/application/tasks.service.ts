import type { SaveImportJobDto } from '../presentation/task-tools.dto.js';
import type { TopicDetails } from '../../../common/domain/planner.types.js';
import { Inject, Injectable } from '@nestjs/common';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import type { UnitOfWork } from '../../../common/application/unit-of-work.js';
import { INJECTION_TOKENS } from '../../../common/constants/injection-tokens.constants.js';
import { LIMITS, PATTERN } from '../../../common/domain/planner.constants.js';
import {
  ApiErrorCode,
  EvidenceType,
  ReviewVerdict,
  TaskStatus,
  UpdateType,
} from '../../../common/domain/planner.enum.js';
import { ensure, required } from '../../../common/domain/planner-error.js';
import type {
  Evidence,
  Page,
  Task,
  TaskReview,
  TaskUpdate,
  Topic,
} from '../../../common/domain/planner.types.js';
import {
  assignee,
  canReview,
  editable,
  expectedTask,
} from '../../../common/domain/task-policy.js';
import { UsersService } from '../../users/application/users.service.js';
import { AssetsService } from '../../assets/application/assets.service.js';
import { GithubIntegrationsService } from '../../github-integrations/application/github-integrations.service.js';
import {
  WORKSPACES_REPOSITORY,
  type WorkspacesRepository,
} from '../../workspaces/domain/workspaces.repository.js';
import type {
  EvidenceDto,
  WorkflowDto,
  CreateTaskDto,
  UpdateTaskDto,
  TaskListQueryDto,
} from '../presentation/tasks.dto.js';
import { DocumentInspector } from '../domain/document-inspector.js';
import {
  buildWorkspaceGraph,
  type WorkspaceGraph,
} from '../domain/workspace-graph.js';
import {
  TASKS_REPOSITORY,
  type TaskListFilter,
  type TaskPatch,
  type TasksRepository,
} from '../domain/tasks.repository.js';

export type TaskDetail = Task & {
  overdue: boolean;
  canEdit: boolean;
  canSubmit: boolean;
  canReview: boolean;
};

@Injectable()
export class TasksService {
  private readonly documents = new DocumentInspector();

  constructor(
    private readonly users: UsersService,
    private readonly assets: AssetsService,
    private readonly github: GithubIntegrationsService,
    @Inject(WORKSPACES_REPOSITORY)
    private readonly workspaces: WorkspacesRepository,
    @Inject(TASKS_REPOSITORY)
    private readonly tasks: TasksRepository,
    @Inject(INJECTION_TOKENS.UNIT_OF_WORK)
    private readonly unitOfWork: UnitOfWork,
  ) {}

  async importJobs(identity: AuthenticatedUserType, workspace: string) {
    const actor = await this.users.current(identity);
    ensure(
      await this.tasks.isOwner(actor.id, workspace),
      ApiErrorCode.FORBIDDEN,
      403,
    );
    return this.tasks.listImportJobs(workspace);
  }
  async importJob(
    identity: AuthenticatedUserType,
    workspace: string,
    id: string,
  ) {
    const actor = await this.users.current(identity);
    ensure(
      await this.tasks.isOwner(actor.id, workspace),
      ApiErrorCode.FORBIDDEN,
      403,
    );
    ensure(PATTERN.ID.test(id), ApiErrorCode.VALIDATION, 400);
    return required(await this.tasks.findImportJob(workspace, id));
  }
  async saveImportJob(
    identity: AuthenticatedUserType,
    workspace: string,
    id: string,
    input: SaveImportJobDto,
  ) {
    const actor = await this.users.current(identity);
    ensure(
      await this.tasks.isOwner(actor.id, workspace),
      ApiErrorCode.FORBIDDEN,
      403,
    );
    ensure(PATTERN.ID.test(id), ApiErrorCode.VALIDATION, 400);
    ensure(
      new Set(input.rows.map((row) => row.id)).size === input.rows.length,
      ApiErrorCode.VALIDATION,
      400,
    );
    ensure(
      input.rows.every((row) =>
        Object.entries(row.values).every(
          ([key, value]) =>
            key.length <= 80 &&
            typeof value === 'string' &&
            value.length <= LIMITS.IMPORT_CELL_CHARS,
        ),
      ),
      ApiErrorCode.VALIDATION,
      400,
    );
    const saved = await this.tasks.saveImportJob(
      workspace,
      id,
      actor.id,
      input,
      input.expectedVersion,
    );
    ensure(saved, ApiErrorCode.VERSION, 409);
    return saved;
  }
  async createImportedTask(
    identity: AuthenticatedUserType,
    workspace: string,
    jobId: string,
    input: CreateTaskDto,
  ): Promise<Task> {
    const job = await this.importJob(identity, workspace, jobId);
    ensure(
      input.importBatch === jobId &&
        job.rows.some((row) => row.id === input.clientRequestId && !row.issue),
      ApiErrorCode.VALIDATION,
      400,
    );
    return this.createTask(identity, workspace, input);
  }
  async reviewHistory(identity: AuthenticatedUserType, workspace: string) {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspace);
    return this.tasks.reviewHistory(
      workspace,
      actor.id,
      await this.tasks.isReviewer(actor.id, workspace),
    );
  }
  async notifications(identity: AuthenticatedUserType, workspace: string) {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspace);
    return this.tasks.notifications(
      workspace,
      actor.id,
      await this.tasks.isOwner(actor.id, workspace),
    );
  }
  async readNotifications(
    identity: AuthenticatedUserType,
    workspace: string,
    id?: string,
  ) {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspace);
    if (id)
      ensure(
        (await this.notifications(identity, workspace)).some(
          (item) => item.id === id,
        ),
        ApiErrorCode.NOT_FOUND,
        404,
      );
    await this.tasks.markNotificationsRead(workspace, actor.id, id);
    return { ok: true };
  }

  async createTopic(
    identity: AuthenticatedUserType,
    workspaceId: string,
    title: string,
    details: TopicDetails = {},
  ): Promise<Topic> {
    const actor = await this.users.current(identity);
    return this.unitOfWork.execute(async (tx) => {
      await this.assertMember(actor.id, workspaceId, tx);
      return this.tasks.createTopic(
        workspaceId,
        title.trim(),
        actor.id,
        tx,
        details,
      );
    });
  }

  async listTopics(
    identity: AuthenticatedUserType,
    workspaceId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<Page<Topic>> {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspaceId);
    this.assertCursor(cursor);
    return this.page(
      await this.tasks.listTopics(workspaceId, cursor, limit + 1),
      limit,
    );
  }

  async updateTopic(
    identity: AuthenticatedUserType,
    workspaceId: string,
    topicId: string,
    title: string,
    expectedWorkspaceVersion: number,
    details: TopicDetails = {},
  ): Promise<Topic> {
    const actor = await this.users.current(identity);
    return this.unitOfWork.execute(async (tx) => {
      await this.assertMember(actor.id, workspaceId, tx);
      const topic = await this.tasks.updateTopic(
        workspaceId,
        topicId,
        title.trim(),
        expectedWorkspaceVersion,
        tx,
        details,
      );
      ensure(topic, ApiErrorCode.WORKSPACE_VERSION, 409);
      return topic;
    });
  }

  async createTask(
    identity: AuthenticatedUserType,
    workspaceId: string,
    input: CreateTaskDto,
  ): Promise<Task> {
    const actor = await this.users.current(identity);
    const inspected = this.documents.inspect(input.description);
    ensure(inspected.assets.length === 0, ApiErrorCode.EVIDENCE, 422);
    const dueAt = new Date(input.dueAt);
    ensure(
      input.title.trim() &&
        (!input.startAt || new Date(input.startAt) <= dueAt),
      ApiErrorCode.VALIDATION,
      400,
    );
    return this.unitOfWork.execute(async (tx) => {
      await this.assertMember(actor.id, workspaceId, tx);
      if (
        input.importBatch ||
        input.externalId ||
        (input.initialProgress ?? 0) > 0
      ) {
        ensure(
          await this.tasks.isOwner(actor.id, workspaceId, tx),
          ApiErrorCode.FORBIDDEN,
          403,
        );
      }
      // A client may lose the response after MongoDB has accepted an import row.
      // Resume only the same owner's row in the same batch, before allocating a key.
      if (input.importBatch && input.clientRequestId) {
        const existing = await this.tasks.findTask(
          workspaceId,
          input.clientRequestId,
          tx,
        );
        if (existing) {
          ensure(
            existing.creator === actor.id &&
              existing.importBatch === input.importBatch &&
              existing.externalId === input.externalId?.trim(),
            ApiErrorCode.DUPLICATE,
            409,
          );
          return existing;
        }
      }
      ensure(dueAt.getTime() > Date.now(), ApiErrorCode.VALIDATION, 400);
      await this.assertReferences(
        workspaceId,
        input.assignee,
        inspected.mentions,
        input.topicId,
        tx,
      );
      return this.tasks.createTask(
        {
          ...(input.clientRequestId ? { id: input.clientRequestId } : {}),
          workspaceId,
          ...(input.topicId ? { topicId: input.topicId } : {}),
          title: input.title.trim(),
          description: inspected.document,
          priority: input.priority ?? 'low',
          labels: input.labels ?? [],
          startAt: input.startAt ? new Date(input.startAt) : undefined,
          initialProgress: input.initialProgress,
          importBatch: input.importBatch,
          externalId: input.externalId?.trim(),
          creator: actor.id,
          assignee: [...new Set(input.assignee)],
          mentions: inspected.mentions,
          dueAt,
        },
        tx,
      );
    });
  }

  async getWorkspaceGraph(
    identity: AuthenticatedUserType,
    workspaceId: string,
  ): Promise<WorkspaceGraph> {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspaceId);
    const now = new Date();
    const [workspace, topics, tasks, members] = await Promise.all([
      this.workspaces.findById(workspaceId),
      this.tasks.listTopics(workspaceId, undefined, 200),
      this.tasks.listTasks(workspaceId, {}, undefined, 200, now),
      this.workspaces.listMembers(workspaceId, undefined, 200),
    ]);
    return buildWorkspaceGraph({
      workspace: required(workspace),
      topics,
      tasks,
      members,
      now,
    });
  }

  async listTasks(
    identity: AuthenticatedUserType,
    workspaceId: string,
    query: TaskListQueryDto,
  ): Promise<Page<Task>> {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspaceId);
    this.assertCursor(query.cursor);
    const filter: TaskListFilter = {
      ...(query.status ? { status: query.status } : {}),
      ...(query.topicId ? { topicId: query.topicId } : {}),
      ...(query.standalone !== undefined
        ? { standalone: query.standalone }
        : {}),
      ...(query.assignee ? { assignee: query.assignee } : {}),
      ...(query.creator ? { creator: query.creator } : {}),
      ...(query.q ? { q: query.q.trim() } : {}),
      ...(query.overdue !== undefined ? { overdue: query.overdue } : {}),
    };
    return this.page(
      await this.tasks.listTasks(
        workspaceId,
        filter,
        query.cursor,
        query.limit + 1,
        new Date(),
      ),
      query.limit,
    );
  }

  async getTask(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
  ): Promise<TaskDetail> {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspaceId);
    const task = required(await this.tasks.findTask(workspaceId, taskId));
    return this.detail(
      task,
      actor.id,
      await this.tasks.isReviewer(actor.id, workspaceId),
    );
  }

  async getByKey(
    identity: AuthenticatedUserType,
    workspaceId: string,
    key: string,
  ): Promise<TaskDetail> {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspaceId);
    const task = required(await this.tasks.findTaskByKey(workspaceId, key));
    return this.detail(
      task,
      actor.id,
      await this.tasks.isReviewer(actor.id, workspaceId),
    );
  }

  async editTask(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    input: UpdateTaskDto,
  ): Promise<Task> {
    const actor = await this.users.current(identity);
    const inspected = input.description
      ? this.documents.inspect(input.description)
      : undefined;
    return this.command(
      actor.id,
      workspaceId,
      taskId,
      input.expectedVersion,
      async (task, tx) => {
        editable(task);
        if (inspected) {
          await this.assertReferences(
            workspaceId,
            task.assignee,
            inspected.mentions,
            task.topicId,
            tx,
          );
          await Promise.all(
            inspected.assets.map((assetId) =>
              this.assets.assertBelongsToTask(assetId, task.id),
            ),
          );
        }
        ensure(
          !input.startAt ||
            new Date(input.startAt) <=
              (input.dueAt ? new Date(input.dueAt) : task.dueAt),
          ApiErrorCode.VALIDATION,
          400,
        );
        const patch: TaskPatch = {
          ...(input.priority ? { priority: input.priority } : {}),
          ...(input.labels ? { labels: input.labels } : {}),
          ...(input.startAt ? { startAt: new Date(input.startAt) } : {}),
          ...(input.title ? { title: input.title.trim() } : {}),
          ...(inspected
            ? { description: inspected.document, mentions: inspected.mentions }
            : {}),
          ...(input.dueAt ? { dueAt: new Date(input.dueAt) } : {}),
        };
        ensure(Object.keys(patch).length > 0, ApiErrorCode.VALIDATION, 400);
        return {
          patch,
          type: UpdateType.EDITED,
          summary: 'Task content edited',
        };
      },
    );
  }

  async assignTask(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    assignees: string[],
    expectedVersion: number,
  ): Promise<Task> {
    const actor = await this.users.current(identity);
    return this.command(
      actor.id,
      workspaceId,
      taskId,
      expectedVersion,
      async (task, tx) => {
        editable(task);
        ensure(
          await this.tasks.areActiveMembers(assignees, workspaceId, tx),
          ApiErrorCode.NOT_FOUND,
          404,
        );
        const unique = [...new Set(assignees)];
        return {
          patch: { assignee: unique },
          type: UpdateType.ASSIGNED,
          summary: 'Task assignees changed',
          changes: { before: task.assignee, after: unique },
        };
      },
    );
  }

  async moveTask(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    input: {
      topicId?: string;
      standalone?: boolean;
      beforeId?: string;
      afterId?: string;
      expectedVersion: number;
    },
  ): Promise<Task> {
    ensure(
      Boolean(input.topicId) !== Boolean(input.standalone),
      ApiErrorCode.VALIDATION,
      400,
    );
    ensure(!(input.beforeId && input.afterId), ApiErrorCode.VALIDATION, 400);
    const actor = await this.users.current(identity);
    return this.command(
      actor.id,
      workspaceId,
      taskId,
      input.expectedVersion,
      async (task, tx) => {
        editable(task);
        const position = await this.tasks.positionForMove(
          workspaceId,
          task.id,
          input.topicId,
          input.beforeId,
          input.afterId,
        );
        ensure(position, ApiErrorCode.VALIDATION, 400);
        if (input.topicId) {
          ensure(
            await this.tasks.topicExists(workspaceId, input.topicId, tx),
            ApiErrorCode.NOT_FOUND,
            404,
          );
        }
        return {
          patch: {
            position,
            ...(input.topicId ? { topicId: input.topicId } : {}),
            ...(input.standalone ? { standalone: true } : {}),
          },
          type: UpdateType.MOVED,
          summary: 'Task moved',
          changes: {
            before: task.topicId ?? null,
            after: input.topicId ?? null,
          },
        };
      },
    );
  }

  async startTask(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    expectedVersion: number,
    summary: string,
  ): Promise<Task> {
    const actor = await this.users.current(identity);
    return this.command(
      actor.id,
      workspaceId,
      taskId,
      expectedVersion,
      async (task, tx) => {
        const isAssigned = task.assignee.includes(actor.id);
        if (!isAssigned && task.assignee.length > 0) {
          ensure(
            await this.tasks.isOwner(actor.id, workspaceId, tx),
            ApiErrorCode.FORBIDDEN,
            403,
          );
        }
        ensure(task.status === TaskStatus.TODO, ApiErrorCode.TRANSITION, 409);
        const patch: TaskPatch = {
          status: TaskStatus.IN_PROGRESS,
          progress: 0,
          ...(task.assignee.length === 0 ? { assignee: [actor.id] } : {}),
        };
        return {
          patch,
          type: UpdateType.STARTED,
          summary,
        };
      },
    );
  }

  async updateProgress(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    expectedVersion: number,
    summary: string,
    progress: number,
  ): Promise<Task> {
    const actor = await this.users.current(identity);
    return this.command(
      actor.id,
      workspaceId,
      taskId,
      expectedVersion,
      (task) => {
        assignee(task, actor);
        ensure(
          task.status === TaskStatus.IN_PROGRESS,
          ApiErrorCode.TRANSITION,
          409,
        );
        return {
          patch: { progress },
          type: UpdateType.PROGRESS,
          summary,
          setCurrentUpdate: true,
        };
      },
    );
  }

  async submit(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    expectedVersion: number,
    summary: string,
    evidenceInput: EvidenceDto[],
  ): Promise<Task> {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspaceId);
    ensure(evidenceInput.length > 0, ApiErrorCode.EVIDENCE, 422);
    const evidence = evidenceInput.map((value) => this.toEvidence(value));
    await this.verifyEvidence(workspaceId, taskId, evidence);
    return this.command(
      actor.id,
      workspaceId,
      taskId,
      expectedVersion,
      (task) => {
        assignee(task, actor);
        ensure(
          task.status === TaskStatus.IN_PROGRESS && task.progress === 100,
          ApiErrorCode.TRANSITION,
          409,
        );
        return {
          patch: { status: TaskStatus.IN_REVIEW, progress: 100 },
          type: UpdateType.SUBMISSION,
          summary,
          evidence,
          snapshot: {
            title: task.title,
            description: structuredClone(task.description),
            assignee: [...task.assignee],
            mentions: [...task.mentions],
          },
          setCurrentUpdate: true,
        };
      },
    );
  }

  async review(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    input: {
      expectedVersion: number;
      updateId: string;
      verdict: ReviewVerdict;
      comment: string;
      progress?: number;
    },
  ): Promise<Task> {
    const actor = await this.users.current(identity);
    return this.command(
      actor.id,
      workspaceId,
      taskId,
      input.expectedVersion,
      async (task) => {
        const update = required(
          await this.tasks.findUpdate(task.id, input.updateId),
        );
        if (input.verdict !== ReviewVerdict.COMMENT)
          ensure(
            await this.tasks.isReviewer(actor.id, workspaceId),
            ApiErrorCode.FORBIDDEN,
            403,
          );
        canReview(task, update, actor.id, input.verdict);
        let patch: TaskPatch = {};
        let type = UpdateType.COMMENTED;
        if (input.verdict === ReviewVerdict.APPROVED) {
          patch = { status: TaskStatus.DONE, progress: 100 };
          type = UpdateType.APPROVED;
        } else if (input.verdict === ReviewVerdict.CHANGES_REQUESTED) {
          ensure(input.progress !== undefined, ApiErrorCode.VALIDATION, 400);
          patch = { status: TaskStatus.IN_PROGRESS, progress: input.progress };
          type = UpdateType.CHANGES_REQUESTED;
        }
        return {
          patch,
          type,
          summary: input.comment,
          review: {
            updateId: update.id,
            creator: actor.id,
            verdict: input.verdict,
            comment: input.comment,
          },
        };
      },
    );
  }

  async reopen(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    expectedVersion: number,
    summary: string,
    progress: number,
  ): Promise<Task> {
    return this.workflow(identity, workspaceId, taskId, {
      action: 'reopen',
      target: TaskStatus.IN_PROGRESS,
      progress,
      expectedVersion,
      summary,
    });
  }

  async workflow(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    input: WorkflowDto,
  ): Promise<Task> {
    const actor = await this.users.current(identity);
    const { action } = input;
    const summary = input.summary.trim();
    ensure(summary.length > 0, ApiErrorCode.VALIDATION, 400);
    return this.command(
      actor.id,
      workspaceId,
      taskId,
      input.expectedVersion,
      async (task, tx) => {
        const owner = await this.tasks.isReviewer(actor.id, workspaceId, tx);
        const pending = task.reopenRequest;
        if (action === 'withdraw') {
          assignee(task, actor);
          ensure(
            task.status === TaskStatus.IN_REVIEW,
            ApiErrorCode.TRANSITION,
            409,
          );
          ensure(
            input.progress != null && input.progress < 100,
            ApiErrorCode.VALIDATION,
            400,
          );
          return {
            patch: { status: TaskStatus.IN_PROGRESS, progress: input.progress },
            type: UpdateType.WITHDRAWN,
            summary,
            setCurrentUpdate: true,
          };
        }
        ensure(task.status === TaskStatus.DONE, ApiErrorCode.TRANSITION, 409);
        if (action === 'cancel' || action === 'reject') {
          ensure(pending, ApiErrorCode.TRANSITION, 409);
          ensure(
            action === 'cancel' ? pending.requester === actor.id : owner,
            ApiErrorCode.FORBIDDEN,
            403,
          );
          return {
            patch: { reopenRequest: null },
            type:
              action === 'cancel' ? UpdateType.CANCELLED : UpdateType.REJECTED,
            summary,
            changes: { request: pending },
          };
        }
        ensure(
          action === 'request' ? !owner : owner,
          ApiErrorCode.FORBIDDEN,
          403,
        );
        ensure(
          action === 'approve' ? !!pending : !pending,
          ApiErrorCode.TRANSITION,
          409,
        );
        const target = pending?.target ?? input.target;
        const progress = pending?.progress ?? input.progress;
        ensure(
          target &&
            progress != null &&
            (target === TaskStatus.IN_REVIEW
              ? progress === 100
              : progress < 100),
          ApiErrorCode.VALIDATION,
          400,
        );
        if (action === 'request') {
          assignee(task, actor);
          const request = {
            requester: actor.id,
            target,
            progress,
            reason: summary,
            requestedAt: new Date(),
          };
          return {
            patch: { reopenRequest: request },
            type: UpdateType.REQUESTED,
            summary,
            changes: { request },
          };
        }
        const patch: TaskPatch = {
          status: target,
          progress,
          reopenRequest: null,
        };
        const changes = { request: pending, from: task.status, target };
        if (target === TaskStatus.IN_REVIEW) {
          const last = required(
            await this.tasks.findUpdate(
              task.id,
              required(task.currentUpdateId),
            ),
          );
          ensure(
            last.snapshot && last.evidence?.length,
            ApiErrorCode.STALE_SUBMISSION,
            409,
          );
          return {
            patch,
            type: UpdateType.REOPENED,
            summary,
            changes,
            snapshot: last.snapshot,
            evidence: last.evidence,
            setCurrentUpdate: true,
          };
        }
        return {
          patch,
          type: UpdateType.REOPENED,
          summary,
          changes,
          setCurrentUpdate: true,
        };
      },
    );
  }

  async listUpdates(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<Page<TaskUpdate>> {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspaceId);
    required(await this.tasks.findTask(workspaceId, taskId));
    if (cursor) {
      ensure(/^\d+$/.test(cursor), ApiErrorCode.INVALID_CURSOR, 400);
    }
    const rows = await this.tasks.listUpdates(taskId, cursor, limit + 1);
    const hasMore = rows.length > limit;
    const items = hasMore ? rows.slice(0, limit) : rows;
    return {
      items,
      nextCursor: hasMore ? String(items.at(-1)?.taskVersion ?? '') : null,
    };
  }

  async getUpdate(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    updateId: string,
  ): Promise<TaskUpdate> {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspaceId);
    required(await this.tasks.findTask(workspaceId, taskId));
    return required(await this.tasks.findUpdate(taskId, updateId));
  }

  async listReviews(
    identity: AuthenticatedUserType,
    workspaceId: string,
    taskId: string,
    updateId: string | undefined,
    cursor: string | undefined,
    limit: number,
  ): Promise<Page<TaskReview>> {
    const actor = await this.users.current(identity);
    await this.assertMember(actor.id, workspaceId);
    required(await this.tasks.findTask(workspaceId, taskId));
    this.assertCursor(cursor);
    if (updateId) required(await this.tasks.findUpdate(taskId, updateId));
    return this.page(
      await this.tasks.listReviews(taskId, updateId, cursor, limit + 1),
      limit,
    );
  }

  private async command(
    actorId: string,
    workspaceId: string,
    taskId: string,
    expectedVersion: number,
    decide: (
      task: Task,
      tx: Parameters<TasksRepository['findTask']>[2],
    ) =>
      | {
          patch: TaskPatch;
          type: UpdateType;
          summary: string;
          evidence?: Evidence[];
          snapshot?: TaskUpdate['snapshot'];
          changes?: Record<string, unknown>;
          setCurrentUpdate?: boolean;
          review?: Parameters<TasksRepository['commitCommand']>[0]['review'];
        }
      | Promise<{
          patch: TaskPatch;
          type: UpdateType;
          summary: string;
          evidence?: Evidence[];
          snapshot?: TaskUpdate['snapshot'];
          changes?: Record<string, unknown>;
          setCurrentUpdate?: boolean;
          review?: Parameters<TasksRepository['commitCommand']>[0]['review'];
        }>,
  ): Promise<Task> {
    return this.unitOfWork.execute(async (tx) => {
      await this.assertMember(actorId, workspaceId, tx);
      const task = required(await this.tasks.findTask(workspaceId, taskId, tx));
      expectedTask(task, expectedVersion);
      const decision = await decide(task, tx);
      const result = await this.tasks.commitCommand(
        {
          workspaceId,
          taskId,
          expectedVersion,
          previous: task,
          patch: decision.patch,
          event: {
            actorId,
            type: decision.type,
            summary: decision.summary.trim(),
            ...(decision.evidence ? { evidence: decision.evidence } : {}),
            ...(decision.snapshot ? { snapshot: decision.snapshot } : {}),
            ...(decision.changes ? { changes: decision.changes } : {}),
          },
          ...(decision.setCurrentUpdate
            ? { setCurrentUpdate: decision.setCurrentUpdate }
            : {}),
          ...(decision.review ? { review: decision.review } : {}),
        },
        tx,
      );
      ensure(result, ApiErrorCode.VERSION, 409);
      return result.task;
    });
  }

  private async assertMember(
    actorId: string,
    workspaceId: string,
    tx?: Parameters<TasksRepository['isMember']>[2],
  ): Promise<void> {
    ensure(PATTERN.ID.test(workspaceId), ApiErrorCode.VALIDATION, 400);
    ensure(
      await this.tasks.isMember(actorId, workspaceId, tx),
      ApiErrorCode.NOT_FOUND,
      404,
    );
  }

  private async assertReferences(
    workspaceId: string,
    assignees: string[],
    mentions: string[],
    topicId: string | undefined,
    tx: Parameters<TasksRepository['isMember']>[2],
  ): Promise<void> {
    ensure(
      assignees.length <= LIMITS.ASSIGNEES &&
        (await this.tasks.areActiveMembers(
          [...assignees, ...mentions],
          workspaceId,
          tx,
        )),
      ApiErrorCode.NOT_FOUND,
      404,
    );
    if (topicId) {
      ensure(
        await this.tasks.topicExists(workspaceId, topicId, tx),
        ApiErrorCode.NOT_FOUND,
        404,
      );
    }
  }

  private detail(task: Task, actorId: string, owner: boolean): TaskDetail {
    const isAssignee = task.assignee.includes(actorId);
    return {
      ...task,
      overdue:
        task.dueAt < new Date() &&
        [TaskStatus.TODO, TaskStatus.IN_PROGRESS].includes(task.status),
      canEdit: [TaskStatus.TODO, TaskStatus.IN_PROGRESS].includes(task.status),
      canSubmit:
        isAssignee &&
        task.progress === 100 &&
        task.status === TaskStatus.IN_PROGRESS,
      canReview:
        owner &&
        task.status === TaskStatus.IN_REVIEW &&
        !task.assignee.includes(actorId),
    };
  }

  private toEvidence(input: EvidenceDto): Evidence {
    if (input.type === EvidenceType.IMAGE) {
      ensure(Boolean(input.assetId), ApiErrorCode.EVIDENCE, 422);
      ensure(!input.url && !input.github, ApiErrorCode.EVIDENCE, 422);
      return { type: EvidenceType.IMAGE, assetId: required(input.assetId) };
    }
    if (input.type === EvidenceType.LINK) {
      ensure(Boolean(input.url), ApiErrorCode.EVIDENCE, 422);
      ensure(!input.assetId && !input.github, ApiErrorCode.EVIDENCE, 422);
      return { type: EvidenceType.LINK, url: required(input.url) };
    }
    ensure(Boolean(input.url && input.github), ApiErrorCode.EVIDENCE, 422);
    ensure(!input.assetId, ApiErrorCode.EVIDENCE, 422);
    return {
      type: EvidenceType.PULL_REQUEST,
      url: required(input.url),
      github: required(input.github),
    };
  }

  private async verifyEvidence(
    workspaceId: string,
    taskId: string,
    evidence: Evidence[],
  ): Promise<void> {
    await Promise.all(
      evidence.map(async (item) => {
        if (item.type === EvidenceType.IMAGE) {
          await this.assets.assertBelongsToTask(item.assetId, taskId);
        } else if (item.type === EvidenceType.PULL_REQUEST) {
          await this.github.verifyPullRequest(
            workspaceId,
            item.github.repositoryId,
            item.github.number,
            item.url,
          );
        }
      }),
    );
  }

  private assertCursor(cursor?: string): void {
    if (cursor)
      ensure(PATTERN.ID.test(cursor), ApiErrorCode.INVALID_CURSOR, 400);
  }

  private page<T extends { id: string }>(rows: T[], limit: number): Page<T> {
    const hasMore = rows.length > limit;
    const items = hasMore ? rows.slice(0, limit) : rows;
    return { items, nextCursor: hasMore ? (items.at(-1)?.id ?? null) : null };
  }
}
