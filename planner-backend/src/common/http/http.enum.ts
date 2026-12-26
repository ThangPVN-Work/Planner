export enum HttpHeader {
  CORRELATION_ID = 'x-correlation-id',
  RESPONSE_TIME_MS = 'x-response-time-ms',
  USER_AGENT = 'user-agent',
}

export enum HttpLogPlaceholder {
  MAX_DEPTH = '[MAX_DEPTH]',
  CIRCULAR = '[CIRCULAR]',
  STREAM = '[STREAM]',
  REDACTED = '[REDACTED]',
  UNKNOWN_REQUEST_ID = 'unknown',
}

export enum HttpLogMessage {
  REQUEST_RECEIVED = 'HTTP request received',
  RESPONSE_COMPLETED = 'HTTP response completed',
  REQUEST_FAILED = 'HTTP request failed',
}

export enum RuntimeEnvironment {
  PRODUCTION = 'production',
}
