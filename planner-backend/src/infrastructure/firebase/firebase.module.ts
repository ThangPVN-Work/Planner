import { Global, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import {
  applicationDefault,
  getApps,
  initializeApp,
  type App,
} from 'firebase-admin/app';
import { getAuth, type Auth } from 'firebase-admin/auth';
import { ENV } from '../../common/constants/environment.constants.js';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';

@Global()
@Module({
  imports: [ConfigModule],
  providers: [
    {
      provide: INJECTION_TOKENS.FIREBASE_APP,
      inject: [ConfigService],
      useFactory: (config: ConfigService): App => {
        const existingApp = getApps()[0];
        if (existingApp) {
          return existingApp;
        }

        return initializeApp({
          credential: applicationDefault(),
          projectId: config.getOrThrow<string>(ENV.FIREBASE_PROJECT_ID),
        });
      },
    },
    {
      provide: INJECTION_TOKENS.FIREBASE_AUTH,
      inject: [INJECTION_TOKENS.FIREBASE_APP],
      useFactory: (app: App): Auth => getAuth(app),
    },
  ],
  exports: [INJECTION_TOKENS.FIREBASE_APP, INJECTION_TOKENS.FIREBASE_AUTH],
})
export class FirebaseModule {}
