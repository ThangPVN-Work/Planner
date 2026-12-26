import { Global, Module } from '@nestjs/common';
import { RedisModule } from '../../infrastructure/redis/redis.module.js';
import { INJECTION_TOKENS } from '../constants/injection-tokens.constants.js';
import { RedisCacheAsideAdapter } from './redis-cache-aside.adapter.js';

@Global()
@Module({
  imports: [RedisModule],
  providers: [
    RedisCacheAsideAdapter,
    {
      provide: INJECTION_TOKENS.APPLICATION_CACHE,
      useExisting: RedisCacheAsideAdapter,
    },
  ],
  exports: [INJECTION_TOKENS.APPLICATION_CACHE],
})
export class ApplicationCacheModule {}
