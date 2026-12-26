import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC_KEY = 'isPublic';

/**
 * Đánh dấu controller hoặc route handler không yêu cầu Firebase ID token.
 * Mọi route không gắn @Public() mặc định đều bị FirebaseAuthGuard bảo vệ.
 */
export const Public = (): MethodDecorator & ClassDecorator =>
  SetMetadata(IS_PUBLIC_KEY, true);
