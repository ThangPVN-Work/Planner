import { Inject, Injectable } from '@nestjs/common';
import type { Redis } from 'ioredis';
import { INJECTION_TOKENS } from '../../../common/constants/injection-tokens.constants.js';
import type { UploadIntent, UploadIntentStore } from '../domain/assets.port.js';

@Injectable()
export class RedisUploadIntentStoreAdapter implements UploadIntentStore {
  constructor(@Inject(INJECTION_TOKENS.REDIS) private readonly redis: Redis) {}

  async put(intent: UploadIntent, ttlSeconds: number): Promise<void> {
    await this.redis.set(
      this.key(intent.token),
      JSON.stringify(intent),
      'EX',
      ttlSeconds,
    );
  }

  async get(token: string): Promise<UploadIntent | null> {
    const value = await this.redis.get(this.key(token));
    return value ? (JSON.parse(value) as UploadIntent) : null;
  }

  async remove(token: string): Promise<void> {
    await this.redis.del(this.key(token));
  }

  private key(token: string): string {
    return `planner:v1:upload-intent:${token}`;
  }
}
