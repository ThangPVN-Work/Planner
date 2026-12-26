import { Controller, Get, Inject } from '@nestjs/common';
import { InjectConnection } from '@nestjs/mongoose';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import type { Redis } from 'ioredis';
import type { Connection } from 'mongoose';
import { Public } from '../../common/auth/public.decorator.js';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';
import {
  HealthDependencyState,
  HealthErrorMessage,
  HealthRoute,
  HealthStatus,
  HealthSwagger,
  RedisClientStatus,
} from './health.enum.js';

@ApiTags(HealthSwagger.TAG)
@Public()
@Controller(HealthRoute.BASE)
export class HealthController {
  constructor(
    @InjectConnection()
    private readonly mongoConnection: Connection,
    @Inject(INJECTION_TOKENS.REDIS)
    private readonly redis: Redis,
  ) {}

  @Get(HealthRoute.LIVE)
  @ApiOperation({ summary: HealthSwagger.LIVE_SUMMARY })
  live(): { status: HealthStatus; timestamp: string } {
    return {
      status: HealthStatus.OK,
      timestamp: new Date().toISOString(),
    };
  }

  @Get(HealthRoute.READY)
  @ApiOperation({ summary: HealthSwagger.READY_SUMMARY })
  async ready(): Promise<{
    status: HealthStatus;
    checks: {
      mongodb: HealthDependencyState;
      redis: HealthDependencyState;
    };
    timestamp: string;
  }> {
    if (Number(this.mongoConnection.readyState) !== 1) {
      throw new Error(HealthErrorMessage.MONGODB_NOT_READY);
    }

    if ((this.redis.status as string) === (RedisClientStatus.WAIT as string)) {
      await this.redis.connect();
    }

    await this.redis.ping();

    return {
      status: HealthStatus.OK,
      checks: {
        mongodb: HealthDependencyState.UP,
        redis: HealthDependencyState.UP,
      },
      timestamp: new Date().toISOString(),
    };
  }
}
