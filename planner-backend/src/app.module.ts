import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { APP_FILTER, APP_GUARD, APP_INTERCEPTOR } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { LoggerModule } from 'nestjs-pino';
import { FirebaseAuthGuard } from './common/auth/firebase-auth.guard.js';
import { ApplicationCacheModule } from './common/cache/application-cache.module.js';
import { ENV } from './common/constants/environment.constants.js';
import { resolveRequestId } from './common/http/request-id.util.js';
import { RequestResponseLoggingInterceptor } from './common/http/request-response-logging.interceptor.js';
import { PlannerExceptionFilter } from './common/http/planner-exception.filter.js';
import { validateEnvironment } from './config/environment.validation.js';
import { DatabaseModule } from './infrastructure/database/database.module.js';
import { PlannerPersistenceModule } from './infrastructure/database/planner-persistence.module.js';
import { FirebaseModule } from './infrastructure/firebase/firebase.module.js';
import { GithubModule } from './infrastructure/github/github.module.js';
import { RedisModule } from './infrastructure/redis/redis.module.js';
import { StorageModule } from './infrastructure/storage/storage.module.js';
import { HealthModule } from './modules/health/health.module.js';
import { AssetsModule } from './modules/assets/assets.module.js';
import { GithubIntegrationsModule } from './modules/github-integrations/github-integrations.module.js';
import { UsersModule } from './modules/users/users.module.js';
import { WorkspacesModule } from './modules/workspaces/workspaces.module.js';
import { TasksModule } from './modules/tasks/tasks.module.js';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      cache: true,
      expandVariables: true,
      validate: validateEnvironment,
    }),
    LoggerModule.forRootAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        pinoHttp: {
          level: config.getOrThrow<string>(ENV.LOG_LEVEL),
          autoLogging: false,
          genReqId: resolveRequestId,
          redact: {
            paths: [
              'req.headers.authorization',
              'req.headers.cookie',
              'req.headers["x-api-key"]',
              'req.body.password',
              'req.body.token',
              'req.body.idToken',
              'req.body.refreshToken',
              'req.body.secret',
              'req.body.privateKey',
              'res.headers["set-cookie"]',
            ],
            censor: '[REDACTED]',
          },
          transport:
            config.get<string>(ENV.NODE_ENV) === 'development'
              ? {
                  target: 'pino-pretty',
                  options: {
                    singleLine: true,
                    colorize: true,
                    translateTime: 'SYS:standard',
                  },
                }
              : undefined,
        },
      }),
    }),
    ThrottlerModule.forRootAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        throttlers: [
          {
            ttl: config.getOrThrow<number>(ENV.THROTTLE_TTL_MS),
            limit: config.getOrThrow<number>(ENV.THROTTLE_LIMIT),
          },
        ],
      }),
    }),
    DatabaseModule,
    PlannerPersistenceModule,
    RedisModule,
    ApplicationCacheModule,
    FirebaseModule,
    StorageModule,
    GithubModule,
    HealthModule,
    AssetsModule,
    GithubIntegrationsModule,
    UsersModule,
    WorkspacesModule,
    TasksModule,
  ],
  providers: [
    {
      provide: APP_GUARD,
      useClass: ThrottlerGuard,
    },
    {
      provide: APP_GUARD,
      useClass: FirebaseAuthGuard,
    },
    {
      provide: APP_INTERCEPTOR,
      useClass: RequestResponseLoggingInterceptor,
    },
    {
      provide: APP_FILTER,
      useClass: PlannerExceptionFilter,
    },
  ],
})
export class AppModule {}
