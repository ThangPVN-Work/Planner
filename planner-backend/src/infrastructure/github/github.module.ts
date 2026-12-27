import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { Global, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { App } from 'octokit';
import { ENV } from '../../common/constants/environment.constants.js';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';

@Global()
@Module({
  imports: [ConfigModule],
  providers: [
    {
      provide: INJECTION_TOKENS.GITHUB_APP,
      inject: [ConfigService],
      useFactory: async (config: ConfigService): Promise<App | null> => {
        const appId = config.get<number>(ENV.GITHUB_APP_ID);
        const rawKeyPath = config
          .get<string>(ENV.GITHUB_PRIVATE_KEY_PATH)
          ?.trim();
        const webhookSecret = config
          .get<string>(ENV.GITHUB_WEBHOOK_SECRET)
          ?.trim();

        if (!appId || !rawKeyPath || !webhookSecret) {
          return null;
        }

        const privateKeyPath = resolve(rawKeyPath);
        const privateKey = await readFile(privateKeyPath, 'utf8');

        return new App({
          appId,
          privateKey,
          webhooks: {
            secret: webhookSecret,
          },
        });
      },
    },
  ],
  exports: [INJECTION_TOKENS.GITHUB_APP],
})
export class GithubModule {}
