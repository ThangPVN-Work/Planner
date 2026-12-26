import {
  createParamDecorator,
  ExecutionContext,
  UnauthorizedException,
} from '@nestjs/common';
import { AuthErrorMessage } from './auth.enum.js';
import type {
  AuthenticatedUserRequest,
  AuthenticatedUserType,
} from './authenticated-user.type.js';

/**
 * Lấy thông tin user đã được FirebaseAuthGuard xác minh từ HTTP request.
 * - @CurrentUser() user: AuthenticatedUserType -> lấy toàn bộ object
 * - @CurrentUser('firebaseUid') uid: string -> lấy riêng một trường
 */
export const CurrentUser = createParamDecorator(
  <K extends keyof AuthenticatedUserType>(
    field: K | undefined,
    context: ExecutionContext,
  ): AuthenticatedUserType | AuthenticatedUserType[K] => {
    const request = context
      .switchToHttp()
      .getRequest<AuthenticatedUserRequest>();
    const user = request.user;

    if (!user) {
      throw new UnauthorizedException(
        AuthErrorMessage.AUTHENTICATED_USER_NOT_FOUND,
      );
    }

    return field ? user[field] : user;
  },
);
