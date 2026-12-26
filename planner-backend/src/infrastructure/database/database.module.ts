import { Global, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { MongooseModule } from '@nestjs/mongoose';
import { ENV } from '../../common/constants/environment.constants.js';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';
import { MongoUnitOfWorkService } from './mongo-unit-of-work.service.js';

@Global()
@Module({
  imports: [
    MongooseModule.forRootAsync({
      imports: [ConfigModule],
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        uri: config.getOrThrow<string>(ENV.MONGODB_URI),
        maxPoolSize: 20,
        minPoolSize: 2,
        serverSelectionTimeoutMS: 10_000,
        socketTimeoutMS: 45_000,
        autoIndex: config.get<string>(ENV.NODE_ENV) !== 'production',
      }),
    }),
  ],
  providers: [
    MongoUnitOfWorkService,
    {
      provide: INJECTION_TOKENS.UNIT_OF_WORK,
      useExisting: MongoUnitOfWorkService,
    },
  ],
  exports: [MongooseModule, INJECTION_TOKENS.UNIT_OF_WORK],
})
export class DatabaseModule {}
