import type { CollectionName } from '../domain/planner.enum.js';
import type {
  Entities,
  Entity,
  DocumentValue,
  ConnectedRepository,
} from '../domain/planner.types.js';
import type { TransactionContext } from '../domain/transaction-context.js';

export type Criterion = {
  field: string;
  value: unknown;
  op?:
    | 'eq'
    | 'in'
    | 'all'
    | 'lt'
    | 'lte'
    | 'gt'
    | 'gte'
    | 'contains'
    | 'absent'
    | 'text';
};
export interface Query {
  where?: Criterion[];
  order?: { field: string; direction: 1 | -1 }[];
  limit?: number;
}
export interface EntityRepository<T extends Entity> {
  get(id: string, tx?: TransactionContext): Promise<T | null>;
  find(query: Query, tx?: TransactionContext): Promise<T[]>;
  insert(value: T, tx?: TransactionContext): Promise<void>;
  replace(
    value: T,
    tx: TransactionContext,
    expectedVersion?: number,
  ): Promise<void>;
  lock(id: string, tx: TransactionContext): Promise<T | null>;
}
export type PlannerRepository = {
  [C in CollectionName]: EntityRepository<Entities[C]>;
};
export interface IdGenerator {
  next(): string;
  token(bytes?: number): string;
  joinCode(): string;
  hash(value: string): string;
}
export interface Clock {
  now(): Date;
}
export interface DocumentValidator {
  inspect(
    input: unknown,
  ): Promise<{ document: DocumentValue; mentions: string[]; assets: string[] }>;
}
export interface IdentityGateway {
  revoke(uid: string): Promise<void>;
}
export interface EphemeralStore {
  put(key: string, value: unknown, seconds: number): Promise<void>;
  get<T>(key: string): Promise<T | null>;
  take<T>(key: string): Promise<T | null>;
  lease(key: string, seconds: number): Promise<string | null>;
  release(key: string, token: string): Promise<void>;
}
export interface ObjectGateway {
  uploadUrl(key: string, mime: string, seconds: number): Promise<string>;
  finalize(
    staging: string,
    target: string,
    mime: string,
    bytes: number,
  ): Promise<void>;
  downloadUrl(key: string, seconds: number): Promise<string>;
  remove(key: string): Promise<void>;
}
export interface GithubGateway {
  installationUrl(state: string): Promise<string>;
  authorizedInstallation(
    installationId: string,
    userToken: string,
  ): Promise<void>;
  available(installationId: string): Promise<ConnectedRepository[]>;
  verifyPullRequest(
    repo: ConnectedRepository,
    number: number,
    url: string,
  ): Promise<void>;
  verifyWebhook(body: Buffer, signature: string): Promise<void>;
}
