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
      useFactory: async (config: ConfigService): Promise<App> => {
        const privateKeyPath = resolve(
          config.getOrThrow<string>(ENV.GITHUB_PRIVATE_KEY_PATH),
        );
        const privateKey = await readFile(privateKeyPath, 'utf8');

        return new App({
          appId: config.getOrThrow<number>(ENV.GITHUB_APP_ID),
          privateKey,
          webhooks: {
            secret: config.getOrThrow<string>(ENV.GITHUB_WEBHOOK_SECRET),
          },
        });
      },
    },
  ],
  exports: [INJECTION_TOKENS.GITHUB_APP],
})
export class GithubModule {}
