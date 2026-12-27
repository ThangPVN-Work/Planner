import { Transform, Type, plainToInstance } from 'class-transformer';
import {
  IsBoolean,
  IsEnum,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsPositive,
  IsString,
  Matches,
  Max,
  Min,
  MinLength,
  validateSync,
  type ValidationError,
} from 'class-validator';

enum NodeEnvironment {
  DEVELOPMENT = 'development',
  TEST = 'test',
  PRODUCTION = 'production',
}

enum LogLevel {
  FATAL = 'fatal',
  ERROR = 'error',
  WARN = 'warn',
  INFO = 'info',
  DEBUG = 'debug',
  TRACE = 'trace',
}

function parseBoolean(value: unknown): unknown {
  if (typeof value === 'boolean') {
    return value;
  }

  if (value === 'true') {
    return true;
  }

  if (value === 'false') {
    return false;
  }

  return value;
}

function emptyToUndefined(value: unknown): unknown {
  return typeof value === 'string' && value.trim() === '' ? undefined : value;
}

export class EnvironmentVariables {
  @IsEnum(NodeEnvironment)
  NODE_ENV: NodeEnvironment = NodeEnvironment.DEVELOPMENT;

  @IsString()
  @IsNotEmpty()
  APP_NAME = 'planner-backend';

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(65_535)
  PORT = 3000;

  @IsString()
  @IsNotEmpty()
  API_PREFIX = 'api/v1';

  @IsString()
  @IsNotEmpty()
  CORS_ORIGINS!: string;

  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(5)
  TRUST_PROXY_HOPS = 0;

  @Transform(({ value }) => parseBoolean(value))
  @IsBoolean()
  SWAGGER_ENABLED = true;

  @IsEnum(LogLevel)
  LOG_LEVEL: LogLevel = LogLevel.INFO;

  @Transform(({ value }) => parseBoolean(value))
  @IsBoolean()
  HTTP_DIAGNOSTICS_ENABLED = true;

  @Transform(({ value }) => parseBoolean(value))
  @IsBoolean()
  HTTP_LOG_BODY = true;

  @Type(() => Number)
  @IsInt()
  @Min(500)
  @Max(20_000)
  HTTP_LOG_BODY_MAX_CHARS = 4_000;

  @Type(() => Number)
  @IsInt()
  @IsPositive()
  THROTTLE_TTL_MS = 60_000;

  @Type(() => Number)
  @IsInt()
  @IsPositive()
  THROTTLE_LIMIT = 120;

  @IsString()
  @Matches(/^mongodb(?:\+srv)?:\/\//)
  MONGODB_URI!: string;

  @IsString()
  @Matches(/^rediss?:\/\//)
  REDIS_URL!: string;

  @IsString()
  @IsNotEmpty()
  FIREBASE_PROJECT_ID!: string;

  @Transform(({ value }) => emptyToUndefined(value))
  @IsOptional()
  @IsString()
  @IsNotEmpty()
  FIREBASE_CLIENT_EMAIL?: string;

  @Transform(({ value }) => emptyToUndefined(value))
  @IsOptional()
  @IsString()
  @IsNotEmpty()
  FIREBASE_PRIVATE_KEY?: string;

  @Transform(({ value }) => emptyToUndefined(value))
  @IsOptional()
  @IsString()
  @IsNotEmpty()
  FIREBASE_SERVICE_ACCOUNT_JSON?: string;

  @Transform(({ value }) => emptyToUndefined(value))
  @IsOptional()
  @IsString()
  @IsNotEmpty()
  GOOGLE_APPLICATION_CREDENTIALS?: string;

  @IsString()
  @IsNotEmpty()
  R2_ACCOUNT_ID!: string;

  @IsString()
  @IsNotEmpty()
  R2_ACCESS_KEY_ID!: string;

  @IsString()
  @IsNotEmpty()
  R2_SECRET_ACCESS_KEY!: string;

  @IsString()
  @MinLength(3)
  R2_BUCKET!: string;

  @Type(() => Number)
  @IsInt()
  @Min(60)
  @Max(3600)
  R2_PRESIGNED_URL_TTL_SECONDS = 900;

  @Transform(({ value }) => emptyToUndefined(value))
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @IsPositive()
  GITHUB_APP_ID?: number;

  @Transform(({ value }) => emptyToUndefined(value))
  @IsOptional()
  @IsString()
  @IsNotEmpty()
  GITHUB_PRIVATE_KEY_PATH?: string;

  @Transform(({ value }) => emptyToUndefined(value))
  @IsOptional()
  @IsString()
  @MinLength(32)
  GITHUB_WEBHOOK_SECRET?: string;
}

function formatValidationErrors(errors: ValidationError[]): string {
  return errors
    .flatMap((error) =>
      Object.values(error.constraints ?? {}).map(
        (message) => `${error.property}: ${message}`,
      ),
    )
    .join('\n');
}

export function validateEnvironment(
  rawEnvironment: Record<string, unknown>,
): EnvironmentVariables {
  const environment = plainToInstance(EnvironmentVariables, rawEnvironment, {
    enableImplicitConversion: false,
    exposeDefaultValues: true,
  });

  const errors = validateSync(environment, {
    skipMissingProperties: false,
    forbidUnknownValues: false,
  });

  if (errors.length > 0) {
    throw new Error(
      `Environment validation failed:\n${formatValidationErrors(errors)}`,
    );
  }

  return environment;
}
