import type { TransactionContext } from '../domain/transaction-context.js';

export interface UnitOfWork {
  execute<T>(work: (context: TransactionContext) => Promise<T>): Promise<T>;
}
