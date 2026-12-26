import { ApiErrorCode } from './planner.enum.js';

export class PlannerError extends Error {
  constructor(
    public readonly code: ApiErrorCode,
    public readonly status = 400,
    public readonly details?: Readonly<Record<string, unknown>>,
  ) {
    super(code);
  }
}
export function ensure(
  condition: unknown,
  code: ApiErrorCode,
  status = 400,
): asserts condition {
  if (!condition) throw new PlannerError(code, status);
}
export function required<T>(value: T | null | undefined): T {
  ensure(value !== undefined && value !== null, ApiErrorCode.NOT_FOUND, 404);
  return value;
}
