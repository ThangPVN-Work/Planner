import { Inject, Injectable, OnApplicationShutdown } from '@nestjs/common';
import type { Redis } from 'ioredis';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';

@Injectable()
export class RedisLifecycleService implements OnApplicationShutdown {
  constructor(
    @Inject(INJECTION_TOKENS.REDIS)
    private readonly redis: Redis,
  ) {}

  async onApplicationShutdown(): Promise<void> {
    if (this.redis.status !== 'end') {
      await this.redis.quit();
    }
  }
}
