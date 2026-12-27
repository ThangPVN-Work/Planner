import { Global, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import {
  applicationDefault,
  cert,
  getApps,
  initializeApp,
  type App,
  type ServiceAccount,
} from 'firebase-admin/app';
import { getAuth, type Auth } from 'firebase-admin/auth';
import { ENV } from '../../common/constants/environment.constants.js';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';

function resolveFirebaseCredential(config: ConfigService) {
  const projectId = config.getOrThrow<string>(ENV.FIREBASE_PROJECT_ID);
  const clientEmail = config.get<string>(ENV.FIREBASE_CLIENT_EMAIL)?.trim();
  const privateKey = config.get<string>(ENV.FIREBASE_PRIVATE_KEY)?.trim();

  if (clientEmail && privateKey) {
    return cert({
      projectId,
      clientEmail,
      privateKey: privateKey.replace(/\\n/g, '\n'),
    });
  }

  const rawJson = config.get<string>(ENV.FIREBASE_SERVICE_ACCOUNT_JSON)?.trim();
  if (rawJson) {
    const decoded = rawJson.startsWith('{')
      ? rawJson
      : Buffer.from(rawJson, 'base64').toString('utf8');
    const parsed = JSON.parse(decoded) as ServiceAccount;
    return cert(parsed);
  }

  return applicationDefault();
}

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
          credential: resolveFirebaseCredential(config),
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
