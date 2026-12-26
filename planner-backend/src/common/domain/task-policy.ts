import { ApiErrorCode, TaskStatus, ReviewVerdict } from './planner.enum.js';
import { ensure } from './planner-error.js';
import type { Task, TaskUpdate, User } from './planner.types.js';

export function expectedTask(task: Task, version: number): void {
  ensure(task.version === version, ApiErrorCode.VERSION, 409);
}
export function editable(task: Task): void {
  ensure(
    task.status === TaskStatus.TODO || task.status === TaskStatus.IN_PROGRESS,
    ApiErrorCode.TRANSITION,
    409,
  );
}
export function assignee(task: Task, user: User): void {
  ensure(task.assignee.includes(user.id), ApiErrorCode.FORBIDDEN, 403);
}
export function canReview(
  task: Task,
  submission: TaskUpdate,
  actorId: string,
  verdict: ReviewVerdict,
): void {
  if (verdict === ReviewVerdict.COMMENT) return;
  ensure(
    task.status === TaskStatus.IN_REVIEW &&
      task.currentUpdateId === submission.id &&
      submission.snapshot,
    ApiErrorCode.STALE_SUBMISSION,
    409,
  );
  ensure(
    !submission.snapshot.assignee.includes(actorId),
    ApiErrorCode.FORBIDDEN,
    403,
  );
}
export function overdue(
  task: Pick<Task, 'status' | 'dueAt'>,
  now: Date,
): boolean {
  return (
    task.dueAt < now &&
    [TaskStatus.TODO, TaskStatus.IN_PROGRESS].includes(task.status)
  );
}
