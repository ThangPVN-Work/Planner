import { randomUUID } from 'node:crypto';
import type { IncomingMessage, ServerResponse } from 'node:http';
import { HttpHeader } from './http.enum.js';

const VALID_CORRELATION_ID = /^[a-zA-Z0-9][a-zA-Z0-9._:-]{0,127}$/;

export function resolveRequestId(
  request: IncomingMessage,
  response: ServerResponse,
): string {
  const rawHeader = request.headers[HttpHeader.CORRELATION_ID];
  const candidate = Array.isArray(rawHeader) ? rawHeader[0] : rawHeader;
  const requestId =
    candidate && VALID_CORRELATION_ID.test(candidate)
      ? candidate
      : randomUUID();

  response.setHeader(HttpHeader.CORRELATION_ID, requestId);
  return requestId;
}
