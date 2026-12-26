import { PersistenceErrorMessage } from '../../common/constants/error-messages.constants.js';
import { Injectable } from '@nestjs/common';
import type { TransactionContext } from '../../common/domain/transaction-context.js';
import type { UnitOfWork } from '../../common/application/unit-of-work.js';

@Injectable()
export class MongoUnitOfWorkService implements UnitOfWork {
  // Standalone MongoDB has no multi-document rollback. Sequence mutations in
  // this process and compensate completed steps on failure, in reverse order.
  private tail: Promise<void> = Promise.resolve();

  async execute<T>(
    work: (context: TransactionContext) => Promise<T>,
  ): Promise<T> {
    const previous = this.tail;
    let release!: () => void;
    this.tail = new Promise<void>((resolve) => {
      release = resolve;
    });
    await previous;
    const undo: Array<() => Promise<unknown>> = [];
    try {
      return await work({ compensate: (action) => undo.push(action) });
    } catch (error) {
      const failures: unknown[] = [];
      for (const action of undo.reverse()) {
        try {
          await action();
        } catch (failure) {
          failures.push(failure);
        }
      }
      if (failures.length)
        throw new AggregateError(
          [error, ...failures],
          PersistenceErrorMessage.WRITE_RECOVERY_FAILED,
        );
      throw error;
    } finally {
      release();
    }
  }
}
