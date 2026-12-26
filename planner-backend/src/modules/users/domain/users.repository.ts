import type { UserStatus } from '../../../common/domain/planner.enum.js';
import type { User } from '../../../common/domain/planner.types.js';

export const USERS_REPOSITORY = Symbol('USERS_REPOSITORY');

export interface UsersRepository {
  findByFirebaseUid(firebaseUid: string): Promise<User | null>;
  findById(id: string): Promise<User | null>;
  createFromIdentity(input: {
    firebaseUid: string;
    email: string;
    displayName: string;
  }): Promise<User>;
  updateDisplayName(id: string, displayName: string): Promise<User | null>;
  updateStatus(id: string, status: UserStatus): Promise<User | null>;
}
