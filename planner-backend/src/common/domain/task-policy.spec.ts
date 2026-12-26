import {
  ApiErrorCode,
  ReviewVerdict,
  TaskStatus,
  UpdateType,
  UserRole,
  UserStatus,
} from './planner.enum.js';
import { PlannerError } from './planner-error.js';
import type { Task, TaskUpdate, User } from './planner.types.js';
import { assignee, canReview, expectedTask, overdue } from './task-policy.js';

const user: User = {
  id: '000000000000000000000001',
  firebaseUid: 'firebase-user',
  email: 'user@example.com',
  displayName: 'User',
  role: UserRole.USER,
  status: UserStatus.ACTIVE,
  workspace_owner: [],
  workspace_member: ['000000000000000000000010'],
  createdAt: new Date(),
  updatedAt: new Date(),
};

const task: Task = {
  id: '000000000000000000000100',
  workspaceId: '000000000000000000000010',
  key: 'PLN-1',
  title: 'Task',
  description: {},
  creator: user.id,
  assignee: [user.id],
  mentions: [],
  status: TaskStatus.IN_REVIEW,
  progress: 100,
  dueAt: new Date('2026-01-01T00:00:00.000Z'),
  position: '1024',
  version: 3,
  currentUpdateId: '000000000000000000000200',
  createdAt: new Date(),
  updatedAt: new Date(),
};

const submission: TaskUpdate = {
  id: '000000000000000000000200',
  taskId: task.id,
  task_updater: user.id,
  update_type: UpdateType.SUBMISSION,
  status: TaskStatus.IN_REVIEW,
  progress: 100,
  summary: 'Ready',
  taskVersion: 2,
  mentions: [],
  snapshot: {
    title: task.title,
    description: task.description,
    assignee: [user.id],
    mentions: [],
  },
  createdAt: new Date(),
};

describe('task policy', () => {
  it('enforces optimistic versions', () => {
    expect(() => expectedTask(task, 2)).toThrow(PlannerError);
    try {
      expectedTask(task, 2);
    } catch (error: unknown) {
      expect((error as PlannerError).code).toBe(ApiErrorCode.VERSION);
    }
  });

  it('allows only assigned members to report progress', () => {
    expect(() => assignee(task, user)).not.toThrow();
    expect(() =>
      assignee(task, { ...user, id: '000000000000000000000099' }),
    ).toThrow(PlannerError);
  });

  it('blocks an assignee from approving their own submission snapshot', () => {
    expect(() =>
      canReview(task, submission, user.id, ReviewVerdict.APPROVED),
    ).toThrow(PlannerError);
  });

  it('does not mark in-review work overdue', () => {
    expect(overdue(task, new Date('2026-12-03T00:00:00.000Z'))).toBe(false);
    expect(
      overdue(
        { status: TaskStatus.IN_PROGRESS, dueAt: task.dueAt },
        new Date('2026-12-03T00:00:00.000Z'),
      ),
    ).toBe(true);
  });
});
