import { S3Client } from '@aws-sdk/client-s3';
import { Global, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { ENV } from '../../common/constants/environment.constants.js';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';

@Global()
@Module({
  imports: [ConfigModule],
  providers: [
    {
      provide: INJECTION_TOKENS.R2_CLIENT,
      inject: [ConfigService],
      useFactory: (config: ConfigService): S3Client => {
        const accountId = config.getOrThrow<string>(ENV.R2_ACCOUNT_ID);

        return new S3Client({
          region: 'auto',
          endpoint: `https://${accountId}.r2.cloudflarestorage.com`,
          credentials: {
            accessKeyId: config.getOrThrow<string>(ENV.R2_ACCESS_KEY_ID),
            secretAccessKey: config.getOrThrow<string>(
              ENV.R2_SECRET_ACCESS_KEY,
            ),
          },
        });
      },
    },
  ],
  exports: [INJECTION_TOKENS.R2_CLIENT],
})
export class StorageModule {}
