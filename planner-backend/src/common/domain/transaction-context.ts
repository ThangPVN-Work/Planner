export interface TransactionContext {
  compensate(action: () => Promise<unknown>): void;
}
