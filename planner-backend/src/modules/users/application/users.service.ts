import { Inject, Injectable } from '@nestjs/common';
import type { Auth } from 'firebase-admin/auth';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import { INJECTION_TOKENS } from '../../../common/constants/injection-tokens.constants.js';
import { LIMITS } from '../../../common/domain/planner.constants.js';
import {
  ApiErrorCode,
  IdentityProvider,
  UserRole,
  UserStatus,
} from '../../../common/domain/planner.enum.js';
import { ensure, required } from '../../../common/domain/planner-error.js';
import type { User } from '../../../common/domain/planner.types.js';
import {
  USERS_REPOSITORY,
  type UsersRepository,
} from '../domain/users.repository.js';

@Injectable()
export class UsersService {
  constructor(
    @Inject(USERS_REPOSITORY)
    private readonly users: UsersRepository,
    @Inject(INJECTION_TOKENS.FIREBASE_AUTH)
    private readonly firebaseAuth: Auth,
  ) {}

  async bootstrap(identity: AuthenticatedUserType): Promise<User> {
    this.assertGoogleIdentity(identity);
    let user = await this.users.findByFirebaseUid(identity.firebaseUid);
    user ??= await this.users.createFromIdentity({
      firebaseUid: identity.firebaseUid,
      email: required(identity.email).trim().toLowerCase(),
      displayName: (identity.name ?? identity.email ?? 'Planner user')
        .trim()
        .slice(0, LIMITS.NAME),
    });
    this.assertActive(user);
    return user;
  }

  async current(identity: AuthenticatedUserType): Promise<User> {
    this.assertGoogleIdentity(identity);
    const user = required(
      await this.users.findByFirebaseUid(identity.firebaseUid),
    );
    this.assertActive(user);
    return user;
  }

  async updateProfile(
    identity: AuthenticatedUserType,
    displayName: string,
  ): Promise<User> {
    const actor = await this.current(identity);
    return required(
      await this.users.updateDisplayName(actor.id, displayName.trim()),
    );
  }

  async revokeSessions(identity: AuthenticatedUserType): Promise<void> {
    const actor = await this.current(identity);
    const now = Math.floor(Date.now() / 1000);
    ensure(
      identity.authTime !== null &&
        now - identity.authTime <= LIMITS.RECENT_AUTH_SECONDS,
      ApiErrorCode.RECENT_AUTH,
      403,
    );
    await this.firebaseAuth.revokeRefreshTokens(actor.firebaseUid);
  }

  async updateStatus(
    identity: AuthenticatedUserType,
    userId: string,
    status: UserStatus,
  ): Promise<User> {
    const actor = await this.current(identity);
    ensure(actor.role === UserRole.ADMIN, ApiErrorCode.FORBIDDEN, 403);
    ensure(actor.id !== userId, ApiErrorCode.FORBIDDEN, 403);
    return required(await this.users.updateStatus(userId, status));
  }

  private assertGoogleIdentity(identity: AuthenticatedUserType): void {
    ensure(
      identity.signInProvider === IdentityProvider.GOOGLE,
      ApiErrorCode.GOOGLE_REQUIRED,
      403,
    );
    ensure(
      identity.emailVerified && Boolean(identity.email),
      ApiErrorCode.GOOGLE_REQUIRED,
      403,
    );
  }

  private assertActive(user: User): void {
    ensure(user.status === UserStatus.ACTIVE, ApiErrorCode.SUSPENDED, 403);
  }
}
