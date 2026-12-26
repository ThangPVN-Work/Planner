import type { UpdateType } from '../../../common/domain/planner.enum.js';
export interface ImportRowRecord {
  id: string;
  values: Record<string, string>;
  issue?: string;
  failure?: string;
  saved: boolean;
}
export interface ImportJob {
  id: string;
  workspaceId: string;
  creator: string;
  fileName: string;
  sheet: string;
  mapping: Record<string, string>;
  rows: ImportRowRecord[];
  version: number;
  createdAt: Date;
  updatedAt: Date;
}
export interface NotificationItem {
  id: string;
  taskId: string;
  key: string;
  title: string;
  actor: string;
  type: UpdateType | 'overdue' | 'member_joined';
  summary: string;
  createdAt: Date;
  read: boolean;
}
export interface NotificationReadState {
  allBefore?: Date;
  ids: string[];
}
