import {
  ArgumentsHost,
  Catch,
  HttpException,
  HttpStatus,
  type ExceptionFilter,
} from '@nestjs/common';
import type { Request, Response } from 'express';
import { PlannerError } from '../domain/planner-error.js';
import { ApiErrorCode } from '../domain/planner.enum.js';
import { resolveRequestId } from './request-id.util.js';

const ERROR_MESSAGES: Partial<Record<ApiErrorCode, string>> = {
  [ApiErrorCode.AUTH_REQUIRED]: 'Authentication is required.',
  [ApiErrorCode.INVALID_TOKEN]: 'The identity token is invalid or expired.',
  [ApiErrorCode.FORBIDDEN]:
    'You do not have permission to perform this action.',
  [ApiErrorCode.NOT_FOUND]: 'The requested resource was not found.',
  [ApiErrorCode.VERSION]: 'The task has changed. Reload before retrying.',
  [ApiErrorCode.WORKSPACE_VERSION]:
    'The workspace has changed. Reload before retrying.',
  [ApiErrorCode.TRANSITION]: 'The requested task transition is invalid.',
};

@Catch()
export class PlannerExceptionFilter implements ExceptionFilter {
  catch(exception: unknown, host: ArgumentsHost): void {
    const context = host.switchToHttp();
    const request = context.getRequest<Request>();
    const response = context.getResponse<Response>();
    const correlationId = resolveRequestId(request, response);

    let status = HttpStatus.INTERNAL_SERVER_ERROR;
    let code = ApiErrorCode.INTERNAL;
    let message = 'An unexpected error occurred.';
    let details: Readonly<Record<string, unknown>> | undefined;

    if (exception instanceof PlannerError) {
      status = exception.status;
      code = exception.code;
      message = ERROR_MESSAGES[exception.code] ?? exception.message;
      details = exception.details;
    } else if (exception instanceof HttpException) {
      status = exception.getStatus();
      code =
        status === HttpStatus.UNAUTHORIZED
          ? ApiErrorCode.AUTH_REQUIRED
          : status === HttpStatus.FORBIDDEN
            ? ApiErrorCode.FORBIDDEN
            : ApiErrorCode.VALIDATION;
      const payload = exception.getResponse();
      message =
        typeof payload === 'string'
          ? payload
          : (this.extractMessage(payload) ?? exception.message);
    }

    response.status(status).json({
      statusCode: status,
      code,
      message,
      correlationId,
      ...(details ? { details } : {}),
    });
  }

  private extractMessage(payload: object): string | undefined {
    if (!('message' in payload)) return undefined;
    const value = payload.message;
    return Array.isArray(value) ? value.join('; ') : String(value);
  }
}
