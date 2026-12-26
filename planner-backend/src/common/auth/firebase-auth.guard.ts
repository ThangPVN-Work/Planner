import {
  CanActivate,
  ExecutionContext,
  Inject,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import type { Auth } from 'firebase-admin/auth';
import { INJECTION_TOKENS } from '../constants/injection-tokens.constants.js';
import { AuthErrorMessage, AuthScheme } from './auth.enum.js';
import type { AuthenticatedUserRequest } from './authenticated-user.type.js';
import { IS_PUBLIC_KEY } from './public.decorator.js';

@Injectable()
export class FirebaseAuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector, //for read meta data
    @Inject(INJECTION_TOKENS.FIREBASE_AUTH)
    private readonly firebaseAuth: Auth,
  ) {}

  private extractBearerToken(
    authorizationHeader: string | string[] | undefined,
  ): string | null {
    const rawHeader = Array.isArray(authorizationHeader)
      ? authorizationHeader[0]
      : authorizationHeader;

    if (!rawHeader) {
      return null;
    }

    const [scheme, token, ...rest] = rawHeader.trim().split(/\s+/);
    if (
      rest.length > 0 ||
      !scheme ||
      !token ||
      scheme.toLowerCase() !== (AuthScheme.BEARER as string)
    ) {
      return null;
    }

    return token;
  }

  async canActivate(context: ExecutionContext): Promise<boolean> {
    //can access if route or controller is Public
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
      //   for check class or func is Public?
    ]);

    if (isPublic) {
      return true;
    }

    // get firebase id token
    const request = context
      .switchToHttp()
      .getRequest<AuthenticatedUserRequest>();
    const token = this.extractBearerToken(request.headers.authorization);

    if (!token) {
      throw new UnauthorizedException(AuthErrorMessage.MISSING_BEARER_TOKEN);
    }

    // verify token with Firebase Admin SDK and attach user to request
    try {
      const decodedToken = await this.firebaseAuth.verifyIdToken(token, true);

      request.user = {
        firebaseUid: decodedToken.uid,
        email: decodedToken.email ?? null,
        emailVerified: decodedToken.email_verified ?? false,
        name: typeof decodedToken.name === 'string' ? decodedToken.name : null,
        picture:
          typeof decodedToken.picture === 'string'
            ? decodedToken.picture
            : null,
        signInProvider: decodedToken.firebase?.sign_in_provider ?? null,
        authTime:
          typeof decodedToken.auth_time === 'number'
            ? decodedToken.auth_time
            : null,
      };

      return true;
    } catch {
      throw new UnauthorizedException(
        AuthErrorMessage.INVALID_OR_EXPIRED_TOKEN,
      );
    }
  }
}
