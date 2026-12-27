import type {
  CollectionName,
  UserRole,
  UserStatus,
  TaskStatus,
  UpdateType,
  InvitationStatus,
  ReviewVerdict,
  EvidenceType,
} from './planner.enum.js';

export type Json =
  null | boolean | number | string | Json[] | { [key: string]: Json };
export type DocumentValue = { [key: string]: Json };
export interface Entity {
  id: string;
  createdAt: Date;
}
export interface User extends Entity {
  firebaseUid: string;
  email: string;
  displayName: string;
  role: UserRole;
  status: UserStatus;
  workspace_owner: string[];
  workspace_member: string[];
  updatedAt: Date;
}
export interface ConnectedRepository {
  githubId: string;
  fullName: string;
  installationId: string;
}
export interface WorkspaceSettings {
  description?: string;
  timezone?: string;
  weekStartsOn?: number;
  labels?: string[];
  reviewerIds?: string[];
}
export interface TopicDetails {
  description?: string;
  color?: string;
}
export interface Workspace extends Entity, WorkspaceSettings {
  memberEvents?: Array<{ id: string; userId: string; createdAt: Date }>;
  name: string;
  taskPrefix: string;
  joinCode?: string;
  joinCodeExpiresAt?: Date;
  nextTaskNumber: number;
  version: number;
  repositories: ConnectedRepository[];
  updatedAt: Date;
}
export interface Invitation extends Entity {
  workspaceId: string;
  email: string;
  tokenHash: string;
  creator: string;
  status: InvitationStatus;
  expiresAt: Date;
}
export interface Topic extends Entity, TopicDetails {
  workspaceId: string;
  title: string;
  position: string;
  creator: string;
  updatedAt: Date;
}
export interface ReopenRequest {
  requester: string;
  target: TaskStatus.IN_PROGRESS | TaskStatus.IN_REVIEW;
  progress: number;
  reason: string;
  requestedAt: Date;
}
export interface Task extends Entity {
  startAt?: Date;
  priority?: string;
  labels?: string[];
  importBatch?: string;
  externalId?: string;
  reopenRequest?: ReopenRequest;
  workspaceId: string;
  topicId?: string;
  key: string;
  title: string;
  description: DocumentValue;
  creator: string;
  assignee: string[];
  mentions: string[];
  status: TaskStatus;
  progress: number;
  dueAt: Date;
  position: string;
  version: number;
  currentUpdateId?: string;
  updatedAt: Date;
}
export type Evidence =
  | { type: EvidenceType.IMAGE; assetId: string }
  | { type: EvidenceType.LINK; url: string }
  | {
      type: EvidenceType.PULL_REQUEST;
      url: string;
      github: { repositoryId: string; number: number };
    };
export interface Snapshot {
  title: string;
  description: DocumentValue;
  assignee: string[];
  mentions: string[];
}
export interface TaskUpdate extends Entity {
  taskId: string;
  task_updater: string;
  update_type: UpdateType;
  status: TaskStatus;
  progress: number;
  summary: string;
  taskVersion: number;
  mentions: string[];
  evidence?: Evidence[];
  snapshot?: Snapshot;
  changes?: Record<string, Json>;
}
export interface TaskReview extends Entity {
  taskId: string;
  updateId: string;
  creator: string;
  verdict: ReviewVerdict;
  comment: string;
}
export interface Asset extends Entity {
  taskId: string;
  creator: string;
  objectKey: string;
  fileName: string;
  mimeType: string;
  byteSize: number;
}
export interface Entities {
  [CollectionName.USERS]: User;
  [CollectionName.WORKSPACES]: Workspace;
  [CollectionName.INVITATIONS]: Invitation;
  [CollectionName.TOPICS]: Topic;
  [CollectionName.TASKS]: Task;
  [CollectionName.UPDATES]: TaskUpdate;
  [CollectionName.REVIEWS]: TaskReview;
  [CollectionName.ASSETS]: Asset;
}
export interface Identity {
  firebaseUid: string;
  email: string | null;
  emailVerified: boolean;
  name: string | null;
  signInProvider: string | null;
  authTime?: number;
}
export interface Page<T> {
  items: T[];
  nextCursor: string | null;
}
