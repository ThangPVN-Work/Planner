import { Inject, Injectable, Logger } from '@nestjs/common';
import type { Redis } from 'ioredis';
import { INJECTION_TOKENS } from '../constants/injection-tokens.constants.js';
import type { ApplicationCache } from './application-cache.port.js';

@Injectable()
export class RedisCacheAsideAdapter implements ApplicationCache {
  private readonly logger = new Logger(RedisCacheAsideAdapter.name);

  constructor(
    @Inject(INJECTION_TOKENS.REDIS)
    private readonly redis: Redis,
  ) {}

  async getOrLoad<T>(
    key: string,
    ttlSeconds: number,
    loader: () => Promise<T>,
  ): Promise<T> {
    try {
      const cached = await this.redis.get(key);
      if (cached !== null) return JSON.parse(cached) as T;
    } catch (error: unknown) {
      this.logger.warn({ key, error }, 'Redis read failed; using source');
    }
    const value = await loader();
    try {
      await this.redis.set(key, JSON.stringify(value), 'EX', ttlSeconds);
    } catch (error: unknown) {
      this.logger.warn(
        { key, error },
        'Redis write failed; returning source data',
      );
    }
    return value;
  }

  async invalidate(...keys: string[]): Promise<void> {
    if (keys.length === 0) return;
    try {
      await this.redis.del(...keys);
    } catch (error: unknown) {
      this.logger.warn({ keys, error }, 'Cache invalidation failed');
    }
  }
}
