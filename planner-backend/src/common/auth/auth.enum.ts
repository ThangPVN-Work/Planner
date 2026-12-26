export enum AuthScheme {
  BEARER = 'bearer',
}

export enum AuthErrorMessage {
  MISSING_BEARER_TOKEN = 'Missing Bearer Firebase ID token',
  INVALID_OR_EXPIRED_TOKEN = 'Invalid or expired Firebase ID token',
  AUTHENTICATED_USER_NOT_FOUND = 'Authenticated user not found',
}
