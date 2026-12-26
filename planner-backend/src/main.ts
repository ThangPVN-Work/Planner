import { ClassSerializerInterceptor, ValidationPipe } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { NestFactory, Reflector } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import compression from 'compression';
import helmet from 'helmet';
import { Logger } from 'nestjs-pino';
import { AppModule } from './app.module.js';
import { APP } from './common/constants/app.constants.js';
import { ENV } from './common/constants/environment.constants.js';

async function bootstrap(): Promise<void> {
  const app = await NestFactory.create<NestExpressApplication>(AppModule, {
    bufferLogs: true,
    rawBody: true,
  });

  const config = app.get(ConfigService);
  const logger = app.get(Logger);

  app.useLogger(logger);
  app.set('trust proxy', config.getOrThrow<number>(ENV.TRUST_PROXY_HOPS));
  app.enableShutdownHooks();
  app.useBodyParser('json', { limit: APP.BODY_LIMIT });
  app.use(helmet());
  app.use(compression());

  const corsOrigins = config
    .getOrThrow<string>(ENV.CORS_ORIGINS)
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);

  app.enableCors({
    origin: corsOrigins,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization', 'X-Correlation-Id'],
    exposedHeaders: ['X-Correlation-Id', 'X-Response-Time-Ms'],
    credentials: false,
    maxAge: 86_400,
  });

  app.setGlobalPrefix(
    config.get<string>(ENV.API_PREFIX, APP.DEFAULT_API_PREFIX),
  );

  app.useGlobalPipes(
    new ValidationPipe({
      transform: true,
      whitelist: true,
      forbidNonWhitelisted: true,
      forbidUnknownValues: true,
      transformOptions: {
        enableImplicitConversion: false,
      },
    }),
  );

  app.useGlobalInterceptors(new ClassSerializerInterceptor(app.get(Reflector)));

  if (config.getOrThrow<boolean>(ENV.SWAGGER_ENABLED)) {
    const swaggerConfig = new DocumentBuilder()
      .setTitle('Planner API')
      .setDescription('REST API cho Planner')
      .setVersion(APP.VERSION)
      .addServer('/')
      .addBearerAuth(
        {
          type: 'http',
          scheme: 'bearer',
          bearerFormat: 'Firebase ID token',
        },
        'firebase',
      )
      .build();

    const document = SwaggerModule.createDocument(app, swaggerConfig, {
      operationIdFactory: (controllerKey, methodKey) =>
        `${controllerKey.replace(/Controller$/, '')}_${methodKey}`,
    });
    SwaggerModule.setup(APP.SWAGGER_PATH, app, document, {
      jsonDocumentUrl: APP.SWAGGER_JSON_PATH,
      swaggerOptions: {
        persistAuthorization: true,
        displayRequestDuration: true,
        filter: true,
        tryItOutEnabled: true,
      },
      customSiteTitle: 'Planner API Documentation',
    });
  }

  const port = config.get<number>(ENV.PORT, APP.DEFAULT_PORT);
  await app.listen(port, '0.0.0.0');

  logger.log(
    `Planner API running at http://localhost:${port}/${config.get<string>(ENV.API_PREFIX)}`,
  );
}

void bootstrap();
