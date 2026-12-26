import type { WorkspaceSettings } from '../../../common/domain/planner.types.js';
import type { TransactionContext } from '../../../common/domain/transaction-context.js';
import type { InvitationStatus } from '../../../common/domain/planner.enum.js';
import type {
  Invitation,
  User,
  Workspace,
} from '../../../common/domain/planner.types.js';

export const WORKSPACES_REPOSITORY = Symbol('WORKSPACES_REPOSITORY');

export interface WorkspacesRepository {
  create(
    input: { name: string; taskPrefix: string; ownerId: string },
    tx: TransactionContext,
  ): Promise<Workspace>;
  findById(id: string, tx?: TransactionContext): Promise<Workspace | null>;
  findByJoinCode(
    code: string,
    tx: TransactionContext,
  ): Promise<Workspace | null>;
  list(
    ids: string[],
    cursor: string | undefined,
    limit: number,
  ): Promise<Workspace[]>;
  isMember(
    userId: string,
    workspaceId: string,
    tx?: TransactionContext,
  ): Promise<boolean>;
  isOwner(
    userId: string,
    workspaceId: string,
    tx?: TransactionContext,
  ): Promise<boolean>;
  listMembers(
    workspaceId: string,
    cursor: string | undefined,
    limit: number,
    query?: string,
  ): Promise<User[]>;
  updateName(
    id: string,
    name: string,
    expectedVersion: number,
    tx: TransactionContext,
    settings?: WorkspaceSettings,
  ): Promise<Workspace | null>;
  rotateJoinCode(
    id: string,
    code: string,
    expiresAt: Date,
    expectedVersion: number,
    tx: TransactionContext,
  ): Promise<Workspace | null>;
  clearJoinCode(
    id: string,
    expectedVersion: number,
    tx: TransactionContext,
  ): Promise<Workspace | null>;
  addMember(
    userId: string,
    workspaceId: string,
    tx: TransactionContext,
  ): Promise<void>;
  removeMember(
    userId: string,
    workspaceId: string,
    tx: TransactionContext,
  ): Promise<void>;
  transferOwnership(
    previousOwnerId: string,
    newOwnerId: string,
    workspaceId: string,
    expectedVersion: number,
    tx: TransactionContext,
  ): Promise<Workspace | null>;
  createInvitation(
    input: {
      workspaceId: string;
      email: string;
      tokenHash: string;
      creator: string;
      expiresAt: Date;
    },
    tx: TransactionContext,
  ): Promise<Invitation>;
  listInvitations(
    workspaceId: string,
    cursor: string | undefined,
    limit: number,
  ): Promise<Invitation[]>;
  findInvitationByHash(
    tokenHash: string,
    tx: TransactionContext,
  ): Promise<Invitation | null>;
  setInvitationStatus(
    workspaceId: string,
    invitationId: string,
    expectedStatus: InvitationStatus,
    status: InvitationStatus,
    tx: TransactionContext,
  ): Promise<Invitation | null>;
}
