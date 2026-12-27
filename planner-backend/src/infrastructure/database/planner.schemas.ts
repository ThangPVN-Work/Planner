import type { ImportJob } from '../../modules/tasks/domain/task-tools.js';
import type { ReopenRequest } from '../../common/domain/planner.types.js';
import { Schema, Types } from 'mongoose';
import {
  CollectionName,
  DocumentFormat,
  EvidenceType,
  InvitationStatus,
  ReviewVerdict,
  TaskStatus,
  UpdateType,
  UserRole,
  UserStatus,
} from '../../common/domain/planner.enum.js';

export const MODEL_NAMES = {
  USER: 'PlannerUser',
  WORKSPACE: 'PlannerWorkspace',
  INVITATION: 'PlannerWorkspaceInvitation',
  TOPIC: 'PlannerTopic',
  TASK: 'PlannerTask',
  UPDATE: 'PlannerTaskUpdate',
  REVIEW: 'PlannerTaskReview',
  ASSET: 'PlannerAsset',
  IMPORT_JOB: 'PlannerImportJob',
} as const;

const objectId = { type: Schema.Types.ObjectId, required: true } as const;
const optionalObjectId = {
  type: Schema.Types.ObjectId,
  required: false,
} as const;

const documentSchema = new Schema(
  {
    format: {
      type: String,
      enum: Object.values(DocumentFormat),
      required: true,
    },
    schemaVersion: { type: Number, enum: [1], required: true },
    id: { type: String, required: true },
    blocks: { type: [Schema.Types.Mixed], required: true },
    metadata: { type: Schema.Types.Mixed, required: true },
  },
  { _id: false, strict: true },
);

const evidenceSchema = new Schema(
  {
    type: { type: String, enum: Object.values(EvidenceType), required: true },
    assetId: optionalObjectId,
    url: { type: String, required: false },
    github: {
      type: new Schema(
        {
          repositoryId: { type: String, required: true },
          number: { type: Number, required: true, min: 1 },
        },
        { _id: false },
      ),
      required: false,
    },
  },
  { _id: false, strict: true },
);

export interface UserDb {
  _id: Types.ObjectId;
  notificationReads?: Record<string, { allBefore?: Date; ids: string[] }>;
  firebaseUid: string;
  email: string;
  displayName: string;
  role: UserRole;
  status: UserStatus;
  workspace_owner: Types.ObjectId[];
  workspace_member: Types.ObjectId[];
  createdAt: Date;
  updatedAt: Date;
}

export const UserSchema = new Schema<UserDb>(
  {
    notificationReads: { type: Schema.Types.Mixed, default: {} },
    firebaseUid: { type: String, required: true, trim: true },
    email: { type: String, required: true, trim: true, lowercase: true },
    displayName: { type: String, required: true, trim: true },
    role: { type: String, enum: Object.values(UserRole), required: true },
    status: { type: String, enum: Object.values(UserStatus), required: true },
    workspace_owner: { type: [Schema.Types.ObjectId], default: [] },
    workspace_member: { type: [Schema.Types.ObjectId], default: [] },
  },
  { collection: CollectionName.USERS, timestamps: true, versionKey: false },
);
UserSchema.index({ firebaseUid: 1 }, { unique: true });
UserSchema.index({ workspace_owner: 1 });
UserSchema.index({ workspace_member: 1 });

export interface RepositoryDb {
  githubId: string;
  fullName: string;
  installationId: string;
}

export interface WorkspaceDb {
  memberEvents?: Array<{ id: string; userId: string; createdAt: Date }>;
  description?: string;
  timezone?: string;
  weekStartsOn?: number;
  labels?: string[];
  reviewerIds?: Types.ObjectId[];
  _id: Types.ObjectId;
  name: string;
  taskPrefix: string;
  joinCode?: string;
  joinCodeExpiresAt?: Date;
  nextTaskNumber: number;
  version: number;
  repositories: RepositoryDb[];
  createdAt: Date;
  updatedAt: Date;
}

const repositorySchema = new Schema<RepositoryDb>(
  {
    githubId: { type: String, required: true },
    fullName: { type: String, required: true },
    installationId: { type: String, required: true },
  },
  { _id: false },
);

export const WorkspaceSchema = new Schema<WorkspaceDb>(
  {
    memberEvents: {
      type: [
        new Schema(
          { id: String, userId: String, createdAt: Date },
          { _id: false },
        ),
      ],
      default: [],
    },
    name: { type: String, required: true, trim: true },
    taskPrefix: { type: String, required: true, trim: true, uppercase: true },
    description: { type: String, default: '' },
    timezone: { type: String, default: 'Asia/Ho_Chi_Minh' },
    weekStartsOn: { type: Number, enum: [0, 1], default: 1 },
    labels: { type: [String], default: [] },
    reviewerIds: { type: [Schema.Types.ObjectId], default: [] },
    joinCode: { type: String, required: false },
    joinCodeExpiresAt: { type: Date, required: false },
    nextTaskNumber: { type: Number, required: true, min: 1, default: 1 },
    version: { type: Number, required: true, min: 1, default: 1 },
    repositories: { type: [repositorySchema], default: [] },
  },
  {
    collection: CollectionName.WORKSPACES,
    timestamps: true,
    versionKey: false,
  },
);
WorkspaceSchema.index({ taskPrefix: 1 }, { unique: true });
WorkspaceSchema.index(
  { joinCode: 1 },
  {
    unique: true,
    partialFilterExpression: { joinCode: { $type: 'string' } },
  },
);

export interface InvitationDb {
  _id: Types.ObjectId;
  workspaceId: Types.ObjectId;
  email: string;
  tokenHash: string;
  creator: Types.ObjectId;
  status: InvitationStatus;
  expiresAt: Date;
  createdAt: Date;
}

export const InvitationSchema = new Schema<InvitationDb>(
  {
    workspaceId: objectId,
    email: { type: String, required: true, trim: true, lowercase: true },
    tokenHash: { type: String, required: true },
    creator: objectId,
    status: {
      type: String,
      enum: Object.values(InvitationStatus),
      required: true,
    },
    expiresAt: { type: Date, required: true },
  },
  {
    collection: CollectionName.INVITATIONS,
    timestamps: { createdAt: true, updatedAt: false },
    versionKey: false,
  },
);
InvitationSchema.index({ tokenHash: 1 }, { unique: true });
InvitationSchema.index(
  { workspaceId: 1, email: 1 },
  {
    unique: true,
    partialFilterExpression: { status: InvitationStatus.PENDING },
  },
);
InvitationSchema.index({ status: 1, expiresAt: 1 });

export interface TopicDb {
  description?: string;
  color?: string;
  _id: Types.ObjectId;
  workspaceId: Types.ObjectId;
  title: string;
  position: Types.Decimal128;
  creator: Types.ObjectId;
  createdAt: Date;
  updatedAt: Date;
}

export const TopicSchema = new Schema<TopicDb>(
  {
    workspaceId: objectId,
    title: { type: String, required: true, trim: true },
    description: { type: String, default: '' },
    color: { type: String, default: 'teal' },
    position: { type: Schema.Types.Decimal128, required: true },
    creator: objectId,
  },
  { collection: CollectionName.TOPICS, timestamps: true, versionKey: false },
);
TopicSchema.index({ workspaceId: 1, position: 1, _id: 1 });

export interface TaskDb {
  startAt?: Date;
  priority?: string;
  labels?: string[];
  importBatch?: string;
  externalId?: string;
  reopenRequest?: ReopenRequest;
  pendingHistory?: { update: UpdateDb; review?: ReviewDb };
  _id: Types.ObjectId;
  workspaceId: Types.ObjectId;
  topicId?: Types.ObjectId;
  key: string;
  title: string;
  description: Record<string, unknown>;
  creator: Types.ObjectId;
  assignee: Types.ObjectId[];
  mentions: Types.ObjectId[];
  status: TaskStatus;
  progress: number;
  dueAt: Date;
  position: Types.Decimal128;
  version: number;
  currentUpdateId?: Types.ObjectId;
  createdAt: Date;
  updatedAt: Date;
}

export const TaskSchema = new Schema<TaskDb>(
  {
    startAt: Date,
    priority: { type: String, default: 'low' },
    labels: [String],
    externalId: String,
    importBatch: String,
    reopenRequest: Schema.Types.Mixed,
    pendingHistory: Schema.Types.Mixed,
    workspaceId: objectId,
    topicId: optionalObjectId,
    key: { type: String, required: true },
    title: { type: String, required: true, trim: true },
    description: { type: documentSchema, required: true },
    creator: objectId,
    assignee: { type: [Schema.Types.ObjectId], default: [] },
    mentions: { type: [Schema.Types.ObjectId], default: [] },
    status: { type: String, enum: Object.values(TaskStatus), required: true },
    progress: { type: Number, required: true, min: 0, max: 100 },
    dueAt: { type: Date, required: true },
    position: { type: Schema.Types.Decimal128, required: true },
    version: { type: Number, required: true, min: 1 },
    currentUpdateId: optionalObjectId,
  },
  { collection: CollectionName.TASKS, timestamps: true, versionKey: false },
);
TaskSchema.index(
  { workspaceId: 1, externalId: 1 },
  {
    unique: true,
    partialFilterExpression: { externalId: { $type: 'string' } },
  },
);
TaskSchema.index({ key: 1 }, { unique: true });
TaskSchema.index({
  workspaceId: 1,
  topicId: 1,
  status: 1,
  position: 1,
  _id: 1,
});
TaskSchema.index({ workspaceId: 1, assignee: 1, status: 1 });
TaskSchema.index({ workspaceId: 1, status: 1, dueAt: 1 });
TaskSchema.index({ workspaceId: 1, createdAt: -1, _id: -1 });
TaskSchema.index({ workspaceId: 1, title: 'text' });

export interface UpdateDb {
  _id: Types.ObjectId;
  taskId: Types.ObjectId;
  task_updater: Types.ObjectId;
  update_type: UpdateType;
  status: TaskStatus;
  progress: number;
  summary: string;
  taskVersion: number;
  mentions: Types.ObjectId[];
  evidence?: Record<string, unknown>[];
  snapshot?: Record<string, unknown>;
  changes?: Record<string, unknown>;
  createdAt: Date;
}

export const UpdateSchema = new Schema<UpdateDb>(
  {
    taskId: objectId,
    task_updater: objectId,
    update_type: {
      type: String,
      enum: Object.values(UpdateType),
      required: true,
    },
    status: { type: String, enum: Object.values(TaskStatus), required: true },
    progress: { type: Number, required: true, min: 0, max: 100 },
    summary: { type: String, required: true, trim: true },
    taskVersion: { type: Number, required: true, min: 1 },
    mentions: { type: [Schema.Types.ObjectId], default: [] },
    evidence: { type: [evidenceSchema], required: false },
    snapshot: { type: Schema.Types.Mixed, required: false },
    changes: { type: Schema.Types.Mixed, required: false },
  },
  {
    collection: CollectionName.UPDATES,
    timestamps: { createdAt: true, updatedAt: false },
    versionKey: false,
  },
);
UpdateSchema.index({ taskId: 1, taskVersion: 1 }, { unique: true });

export interface ReviewDb {
  _id: Types.ObjectId;
  taskId: Types.ObjectId;
  updateId: Types.ObjectId;
  creator: Types.ObjectId;
  verdict: ReviewVerdict;
  comment: string;
  createdAt: Date;
}

export const ReviewSchema = new Schema<ReviewDb>(
  {
    taskId: objectId,
    updateId: objectId,
    creator: objectId,
    verdict: {
      type: String,
      enum: Object.values(ReviewVerdict),
      required: true,
    },
    comment: { type: String, required: true, trim: true },
  },
  {
    collection: CollectionName.REVIEWS,
    timestamps: { createdAt: true, updatedAt: false },
    versionKey: false,
  },
);
ReviewSchema.index({ updateId: 1, createdAt: 1 });

export interface AssetDb {
  _id: Types.ObjectId;
  taskId: Types.ObjectId;
  creator: Types.ObjectId;
  objectKey: string;
  fileName: string;
  mimeType: string;
  byteSize: number;
  createdAt: Date;
}

export const AssetSchema = new Schema<AssetDb>(
  {
    taskId: objectId,
    creator: objectId,
    objectKey: { type: String, required: true },
    fileName: { type: String, required: true },
    mimeType: { type: String, required: true },
    byteSize: { type: Number, required: true, min: 0 },
  },
  {
    collection: CollectionName.ASSETS,
    timestamps: { createdAt: true, updatedAt: false },
    versionKey: false,
  },
);
AssetSchema.index({ objectKey: 1 }, { unique: true });
AssetSchema.index({ taskId: 1 });

export interface ImportJobDb extends Omit<
  ImportJob,
  'id' | 'workspaceId' | 'creator'
> {
  _id: Types.ObjectId;
  workspaceId: Types.ObjectId;
  creator: Types.ObjectId;
}
export const ImportJobSchema = new Schema<ImportJobDb>(
  {
    workspaceId: objectId,
    creator: objectId,
    fileName: { type: String, required: true },
    sheet: { type: String, required: true },
    mapping: { type: Schema.Types.Mixed, required: true },
    rows: {
      type: [
        new Schema(
          {
            id: { type: String, required: true },
            values: { type: Schema.Types.Mixed, required: true },
            issue: String,
            failure: String,
            saved: { type: Boolean, default: false },
          },
          { _id: false },
        ),
      ],
      required: true,
    },
    version: { type: Number, default: 1, min: 1 },
  },
  { collection: 'task_import_jobs', timestamps: true, versionKey: false },
);
ImportJobSchema.index({ workspaceId: 1, _id: -1 });
