import type { ImportJob, NotificationItem } from './task-tools.js';
import type {
  ReviewVerdict,
  TaskStatus,
  UpdateType,
} from '../../../common/domain/planner.enum.js';
import type { TransactionContext } from '../../../common/domain/transaction-context.js';
import type {
  DocumentValue,
  Evidence,
  Task,
  ReopenRequest,
  TaskReview,
  TaskUpdate,
  Topic,
} from '../../../common/domain/planner.types.js';

import type { TopicDetails } from '../../../common/domain/planner.types.js';
export const TASKS_REPOSITORY = Symbol('TASKS_REPOSITORY');

export interface TaskListFilter {
  status?: TaskStatus[];
  topicId?: string;
  standalone?: boolean;
  assignee?: string;
  creator?: string;
  q?: string;
  overdue?: boolean;
}

export interface TaskEventInput {
  actorId: string;
  type: UpdateType;
  summary: string;
  evidence?: Evidence[];
  snapshot?: {
    title: string;
    description: DocumentValue;
    assignee: string[];
    mentions: string[];
  };
  changes?: Record<string, unknown>;
}

export interface TaskPatch {
  startAt?: Date;
  priority?: string;
  labels?: string[];
  reopenRequest?: ReopenRequest | null;
  title?: string;
  description?: DocumentValue;
  assignee?: string[];
  mentions?: string[];
  topicId?: string;
  standalone?: boolean;
  position?: string;
  dueAt?: Date;
  status?: TaskStatus;
  progress?: number;
}

export interface ReviewInput {
  updateId: string;
  creator: string;
  verdict: ReviewVerdict;
  comment: string;
}

export interface TasksRepository {
  listImportJobs(workspace: string): Promise<ImportJob[]>;
  findImportJob(workspace: string, id: string): Promise<ImportJob | null>;
  saveImportJob(
    workspace: string,
    id: string,
    creator: string,
    input: Pick<ImportJob, 'fileName' | 'sheet' | 'mapping' | 'rows'>,
    expectedVersion: number,
  ): Promise<ImportJob | null>;
  reviewHistory(
    workspace: string,
    user: string,
    owner: boolean,
  ): Promise<NotificationItem[]>;
  notifications(
    workspace: string,
    user: string,
    owner: boolean,
  ): Promise<NotificationItem[]>;
  markNotificationsRead(
    workspace: string,
    user: string,
    id?: string,
  ): Promise<void>;

  isMember(
    userId: string,
    workspaceId: string,
    tx?: TransactionContext,
  ): Promise<boolean>;
  isOwner(
    userId: string,
    workspaceId: string,
    tx?: TransactionContext,
  ): Promise<boolean>;
  isReviewer(
    userId: string,
    workspaceId: string,
    tx?: TransactionContext,
  ): Promise<boolean>;
  areActiveMembers(
    userIds: string[],
    workspaceId: string,
    tx?: TransactionContext,
  ): Promise<boolean>;
  createTopic(
    workspaceId: string,
    title: string,
    creator: string,
    tx: TransactionContext,
    details?: TopicDetails,
  ): Promise<Topic>;
  listTopics(
    workspaceId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<Topic[]>;
  updateTopic(
    workspaceId: string,
    topicId: string,
    title: string,
    expectedWorkspaceVersion: number,
    tx: TransactionContext,
    details?: TopicDetails,
  ): Promise<Topic | null>;
  topicExists(
    workspaceId: string,
    topicId: string,
    tx?: TransactionContext,
  ): Promise<boolean>;
  createTask(
    input: {
      id?: string;
      startAt?: Date;
      priority?: string;
      labels?: string[];
      importBatch?: string;
      externalId?: string;
      initialProgress?: number;
      workspaceId: string;
      topicId?: string;
      title: string;
      description: DocumentValue;
      creator: string;
      assignee: string[];
      mentions: string[];
      dueAt: Date;
    },
    tx: TransactionContext,
  ): Promise<Task>;
  findTask(
    workspaceId: string,
    taskId: string,
    tx?: TransactionContext,
  ): Promise<Task | null>;
  findTaskByKey(workspaceId: string, key: string): Promise<Task | null>;
  listTasks(
    workspaceId: string,
    filter: TaskListFilter,
    cursor: string | undefined,
    limit: number,
    now: Date,
  ): Promise<Task[]>;
  positionForMove(
    workspace: string,
    taskId: string,
    topicId: string | undefined,
    beforeId?: string,
    afterId?: string,
  ): Promise<string | null>;
  commitCommand(
    input: {
      previous: Task;
      workspaceId: string;
      taskId: string;
      expectedVersion: number;
      patch: TaskPatch;
      event: TaskEventInput;
      setCurrentUpdate?: boolean;
      review?: ReviewInput;
    },
    tx: TransactionContext,
  ): Promise<{ task: Task; update: TaskUpdate; review?: TaskReview } | null>;
  findUpdate(taskId: string, updateId: string): Promise<TaskUpdate | null>;
  listUpdates(
    taskId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<TaskUpdate[]>;
  listReviews(
    taskId: string,
    updateId: string | undefined,
    cursor: string | undefined,
    limit: number,
  ): Promise<TaskReview[]>;
}
