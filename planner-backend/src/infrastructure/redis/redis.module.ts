import { Global, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { Redis } from 'ioredis';
import { ENV } from '../../common/constants/environment.constants.js';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';
import { RedisLifecycleService } from './redis-lifecycle.service.js';

@Global()
@Module({
  imports: [ConfigModule],
  providers: [
    {
      provide: INJECTION_TOKENS.REDIS,
      inject: [ConfigService],
      useFactory: (config: ConfigService): Redis =>
        new Redis(config.getOrThrow<string>(ENV.REDIS_URL), {
          lazyConnect: true,
          maxRetriesPerRequest: 2,
          enableReadyCheck: true,
        }),
    },
    RedisLifecycleService,
  ],
  exports: [INJECTION_TOKENS.REDIS],
})
export class RedisModule {}
