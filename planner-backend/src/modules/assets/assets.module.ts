import { Module } from '@nestjs/common';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';
import { UsersModule } from '../users/users.module.js';
import { AssetsService } from './application/assets.service.js';
import { R2AssetStorageAdapter } from './infrastructure/r2-asset-storage.adapter.js';
import { RedisUploadIntentStoreAdapter } from './infrastructure/redis-upload-intent-store.adapter.js';
import { AssetsController } from './presentation/assets.controller.js';

@Module({
  imports: [UsersModule],
  controllers: [AssetsController],
  providers: [
    AssetsService,
    R2AssetStorageAdapter,
    RedisUploadIntentStoreAdapter,
    {
      provide: INJECTION_TOKENS.ASSET_STORAGE,
      useExisting: R2AssetStorageAdapter,
    },
    {
      provide: INJECTION_TOKENS.UPLOAD_INTENT_STORE,
      useExisting: RedisUploadIntentStoreAdapter,
    },
  ],
  exports: [AssetsService],
})
export class AssetsModule {}
