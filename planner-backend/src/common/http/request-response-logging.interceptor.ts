import {
  CallHandler,
  ExecutionContext,
  HttpException,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { Request, Response } from 'express';
import { PinoLogger } from 'nestjs-pino';
import type { Observable } from 'rxjs';
import { tap } from 'rxjs/operators';
import { ENV } from '../constants/environment.constants.js';
import { PlannerError } from '../domain/planner-error.js';
import {
  HttpHeader,
  HttpLogMessage,
  HttpLogPlaceholder,
  RuntimeEnvironment,
} from './http.enum.js';

type RequestWithId = Request & {
  id?: string | number;
};

const SENSITIVE_FIELD =
  /password|passcode|token|authorization|cookie|secret|private.?key|credential/i;
const MAX_LOG_DEPTH = 5;

function sanitizeForLog(
  value: unknown,
  depth = 0,
  seen = new WeakSet<object>(),
): unknown {
  if (value === null || value === undefined) {
    return value;
  }

  if (
    typeof value === 'string' ||
    typeof value === 'number' ||
    typeof value === 'boolean'
  ) {
    return value;
  }

  if (typeof value === 'bigint') {
    return value.toString();
  }

  if (value instanceof Date) {
    return value.toISOString();
  }

  if (Buffer.isBuffer(value)) {
    return `[BINARY ${value.byteLength} bytes]`;
  }

  if (depth >= MAX_LOG_DEPTH) {
    return HttpLogPlaceholder.MAX_DEPTH;
  }

  if (Array.isArray(value)) {
    return value.map((item) => sanitizeForLog(item, depth + 1, seen));
  }

  if (typeof value === 'object') {
    if (seen.has(value)) {
      return HttpLogPlaceholder.CIRCULAR;
    }

    seen.add(value);

    const record = value as Record<string, unknown>;
    if (typeof record.pipe === 'function') {
      return HttpLogPlaceholder.STREAM;
    }

    return Object.fromEntries(
      Object.entries(record).map(([key, childValue]) => [
        key,
        SENSITIVE_FIELD.test(key)
          ? HttpLogPlaceholder.REDACTED
          : sanitizeForLog(childValue, depth + 1, seen),
      ]),
    );
  }

  if (typeof value === 'symbol') {
    return value.toString();
  }

  if (typeof value === 'function') {
    return `[Function ${value.name || 'anonymous'}]`;
  }

  return `[${typeof value}]`;
}

function limitLogValue(value: unknown, maxChars: number): unknown {
  const sanitized = sanitizeForLog(value);
  const serialized = JSON.stringify(sanitized);

  if (!serialized || serialized.length <= maxChars) {
    return sanitized;
  }

  return {
    truncated: true,
    originalLength: serialized.length,
    preview: serialized.slice(0, maxChars),
  };
}

function normalizeError(error: unknown): Record<string, unknown> {
  if (error instanceof Error) {
    return {
      name: error.name,
      message: error.message,
      stack: error.stack,
    };
  }

  return {
    value: sanitizeForLog(error),
  };
}

@Injectable()
export class RequestResponseLoggingInterceptor implements NestInterceptor {
  constructor(
    private readonly config: ConfigService,
    private readonly logger: PinoLogger,
  ) {
    this.logger.setContext(RequestResponseLoggingInterceptor.name);
  }

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    if (
      context.getType() !== 'http' ||
      !this.config.getOrThrow<boolean>(ENV.HTTP_DIAGNOSTICS_ENABLED)
    ) {
      return next.handle();
    }

    const http = context.switchToHttp();
    const request = http.getRequest<RequestWithId>();
    const response = http.getResponse<Response>();
    const startedAt = performance.now();
    const requestId = String(
      request.id ??
        response.getHeader(HttpHeader.CORRELATION_ID) ??
        HttpLogPlaceholder.UNKNOWN_REQUEST_ID,
    );
    const maxChars = this.config.getOrThrow<number>(
      ENV.HTTP_LOG_BODY_MAX_CHARS,
    );
    const logBody =
      this.config.getOrThrow<boolean>(ENV.HTTP_LOG_BODY) &&
      (this.config.getOrThrow<string>(ENV.NODE_ENV) as RuntimeEnvironment) !==
        RuntimeEnvironment.PRODUCTION;

    this.logger.info(
      {
        requestId,
        method: request.method,
        url: request.originalUrl,
        ip: request.ip,
        userAgent: request.get(HttpHeader.USER_AGENT),
        params: limitLogValue(request.params, maxChars),
        query: limitLogValue(request.query, maxChars),
        body: logBody ? limitLogValue(request.body, maxChars) : undefined,
      },
      HttpLogMessage.REQUEST_RECEIVED,
    );

    return next.handle().pipe(
      tap({
        next: (responseBody: unknown) => {
          const durationMs = Number((performance.now() - startedAt).toFixed(2));
          response.setHeader(
            HttpHeader.RESPONSE_TIME_MS,
            durationMs.toString(),
          );

          this.logger.info(
            {
              requestId,
              method: request.method,
              url: request.originalUrl,
              statusCode: response.statusCode,
              durationMs,
              body: logBody ? limitLogValue(responseBody, maxChars) : undefined,
            },
            HttpLogMessage.RESPONSE_COMPLETED,
          );
        },
        error: (error: unknown) => {
          const durationMs = Number((performance.now() - startedAt).toFixed(2));
          const statusCode =
            error instanceof HttpException
              ? error.getStatus()
              : error instanceof PlannerError
                ? error.status
                : 500;

          if (!response.headersSent) {
            response.setHeader(
              HttpHeader.RESPONSE_TIME_MS,
              durationMs.toString(),
            );
          }

          this.logger.error(
            {
              requestId,
              method: request.method,
              url: request.originalUrl,
              statusCode,
              durationMs,
              error: normalizeError(error),
            },
            HttpLogMessage.REQUEST_FAILED,
          );
        },
      }),
    );
  }
}
