# Planner Backend Super Guide

> **Cấu hình hiện hành** dùng MongoDB standalone và một instance backend. Khi gặp mô tả cũ về transaction hoặc rollback nhiều document trong thiết kế bên dưới, áp dụng mục 22.5 và [hướng dẫn Compose](../../deploy/README.md). Code thực thi và test trong `planner-backend` là căn cứ cho luồng ghi.

> Hướng dẫn xây dựng Planner Backend từ số 0 bằng NestJS. Tài liệu được viết cho Planner — một công cụ quản lý task đơn giản dành cho team nhỏ, không phải bản sao của Jira hoặc Trello.

**Trạng thái tài liệu:** Hướng dẫn cấu hình và hợp đồng triển khai backend từ Phần I–XII. Mục 26–38 bổ sung nghiệp vụ, API, bảo mật, vận hành và nghiệm thu; không có nghĩa code đã được triển khai hoặc test đã đạt. Đối chiếu với thiết kế 8 collection trong `docs/database/` và quy tắc ESM tại `planner-backend/AGENTS.md`.

**Cách đọc:** Mục 1–21 cấu hình nền tảng; mục 22 là ví dụ pattern rút gọn; mục 23 là cách dùng Postman; mục 26–38 là contract nghiệp vụ và tiêu chí triển khai. Nếu ví dụ pattern thiếu field/policy, áp dụng contract nghiệp vụ và thiết kế database, không sao chép ví dụ thành schema sản phẩm.

---

## 0. Những quyết định kỹ thuật đã chốt

| Thành phần | Lựa chọn | Vai trò trong Planner |
|---|---|---|
| Runtime | Node.js 22 LTS | Chạy NestJS và tương thích Firebase Admin hiện tại |
| Backend | NestJS 11 + TypeScript strict | Modular Monolith, REST API |
| Database | MongoDB + Mongoose | Lưu user, workspace, topic, task, update, review và asset metadata |
| Cache/hạ tầng phụ | Redis | Cache-aside, rate limit và idempotency |
| Authentication | Firebase Authentication + Firebase Admin | Flutter đăng nhập Google; backend xác minh Firebase ID token |
| Object storage | Cloudflare R2 qua AWS SDK S3 | Lưu ảnh/file; MongoDB chỉ lưu metadata |
| GitHub | GitHub App + Octokit | Workspace kết nối nhiều repository và xác minh PR |
| API | REST `/api/v1` | Dễ triển khai và đủ cho Flutter web/mobile |
| Documentation | Swagger/OpenAPI | Test API và sinh contract cho client |
| Logging | Pino qua `nestjs-pino` | Structured log, che dữ liệu nhạy cảm |
| Service topology | Mỗi service deploy độc lập | Backend chỉ kết nối MongoDB, Redis, R2, Firebase và GitHub qua endpoint/credential riêng |

### 0.1. Những thứ chưa đưa vào kiến trúc

Planner MVP **không cần** PostgreSQL, ScyllaDB, RabbitMQ, Kafka, GraphQL, microservices, event sourcing, Kubernetes hoặc WebSocket. Chỉ bổ sung một công nghệ khi đã có use case thật và đo được nhu cầu.

### 0.2. Kiến trúc tổng quát

Planner sử dụng **Modular Monolith**. Mỗi domain nằm trong một NestJS module, nhưng toàn bộ ứng dụng chạy trong một process và dùng chung MongoDB connection pool.

```text
Flutter Web / Android
        |
        | HTTPS REST + Firebase ID token
        v
NestJS API (/api/v1)
        |
        +-- Auth Guard ------> Firebase Admin
        +-- Domain Modules --> MongoDB
        +-- Asset Module ----> Cloudflare R2
        +-- GitHub Module ---> GitHub App / Octokit
        +-- Cache/limit -----> Redis
```

Các module nghiệp vụ dự kiến:

```text
auth
users
workspaces
topics
tasks
task-updates
task-reviews
assets
github-integrations
health
```

---

## Lộ trình A–Z của bộ tài liệu

1. **Phần I — Configuration:** tạo project, dependencies, environment, kết nối MongoDB/Redis độc lập, Firebase, R2, GitHub, Swagger, logging và health check.
2. **Phần II — Foundation:** Repository, Adapter, Strategy, State, cache-aside, interceptor, response/error contract, guards, pipes, pagination và MongoDB standalone.
3. **Phần III — Authentication & Users:** Firebase Google login, đồng bộ user, current-user decorator và profile.
4. **Phần IV — Workspaces:** tạo workspace, owner/member, join code/invitation, leave/remove/transfer ownership.
5. **Phần V — GitHub Integration:** cài GitHub App, kết nối N repository và xác minh PR evidence.
6. **Phần VI — Topics & Tasks:** schema, key `PLN-1`, CRUD, position, assignee, mention, filter và pagination.
7. **Phần VII — Progress & History:** optimistic concurrency, task updates và lịch sử thay đổi.
8. **Phần VIII — Review Workflow:** submit, approve, changes requested và reopen.
9. **Phần IX — Assets & Rich Description:** presigned upload/download R2 và DisNoteDocument JSON.
10. **Phần X — Security & Quality:** authorization, tenant isolation, rate limit, audit, Postman collection, unit/integration/E2E tests.
11. **Phần XI — Deployment không Docker:** Node.js process, build artifact, environment secrets, migration/index setup và backup/restore; xem mục 36.
12. **Phần XII — Flutter Contract:** OpenAPI, error model, auth header và luồng tích hợp web/mobile.

---

# PHẦN I — KHỞI TẠO VÀ CẤU HÌNH TOÀN BỘ BACKEND

## 1. Kết quả cần đạt

Sau khi hoàn thành phần này, hệ thống phải thỏa mãn:

- `npm run start:dev` khởi động NestJS thành công.
- MongoDB và Redis được deploy độc lập; backend kết nối tới endpoint riêng của từng môi trường.
- Thiếu hoặc sai biến môi trường làm ứng dụng dừng ngay khi khởi động.
- Swagger hoạt động tại `http://localhost:3000/api/docs`.
- Liveness hoạt động tại `GET http://localhost:3000/api/v1/health/live`.
- Readiness xác nhận MongoDB và Redis hoạt động tại `GET /api/v1/health/ready`.
- Firebase Admin, Cloudflare R2 và GitHub App có provider riêng, không khởi tạo rải rác trong business code.
- Secret không được commit vào Git.

---

## 2. Kiểm tra công cụ trên máy

Mở Bash (Git Bash hoặc WSL):

```bash
node --version
npm --version
git --version
```

Baseline dùng cho tài liệu này:

```text
Node.js: 22.x
npm: 10.x trở lên
Nest CLI: 11.x
Git: 2.x
```

Nếu chưa có Nest CLI:

```bash
npm install --global @nestjs/cli
nest --version
```

Không cài MongoDB hoặc Redis bên trong project backend. Mỗi service có deployment, hostname, credential, monitoring và vòng đời riêng. Máy development chỉ cần quyền mạng để truy cập MongoDB/Redis development.

---

## 3. Tạo project NestJS

Nếu thư mục backend chưa tồn tại:

```bash
cd /d/code/Planner
nest new planner-backend --package-manager npm --strict
cd planner-backend
```

Khi Nest CLI hỏi Git, có thể chọn `Yes` nếu `planner-backend` sẽ là repository độc lập.

Chạy project mặc định để kiểm tra:

```bash
npm run start:dev
```

Mở terminal khác:

```bash
curl --fail --silent --show-error http://localhost:3000
```

Sau khi nhận được phản hồi mặc định, nhấn `Ctrl+C` ở terminal chạy server.

---

## 4. Cài dependencies

### 4.1. Dependencies runtime

Chạy trong `planner-backend`:

```bash
npm install \
  @nestjs/config@4 \
  @nestjs/mongoose@11 \
  @nestjs/swagger@11 \
  @nestjs/throttler@6 \
  @nestjs/terminus@11 \
  mongoose@8 \
  class-validator@0.14 \
  class-transformer@0.5 \
  firebase-admin \
  ioredis \
  @aws-sdk/client-s3 \
  @aws-sdk/s3-request-presigner \
  octokit \
  helmet \
  compression \
  nestjs-pino \
  pino-http
```

### 4.2. Dependencies dùng khi development/test

Giữ các major ở mục 4.1 cho baseline NestJS 11. Không cài `@nestjs/swagger` không kèm phiên bản vì bản mới có thể yêu cầu NestJS 12. Các package tích hợp có số major riêng (ví dụ config 4, throttler 6), không đồng loạt đổi tất cả thành 11. Không dùng `--force` hoặc `--legacy-peer-deps` để bỏ qua xung đột peer dependency. Commit `package-lock.json` sau khi cài thành công; dùng `npm ci` khi cài lại theo lockfile.

```bash
npm install --save-dev \
  @types/compression \
  cross-env \
  mongodb-memory-server
```

### 4.3. Tại sao cần từng dependency?

| Package | Công dụng |
|---|---|
| `@nestjs/config` | Nạp environment và cung cấp `ConfigService` |
| `class-validator`, `class-transformer` | Validate/transform cả environment lẫn HTTP DTO |
| `@nestjs/mongoose`, `mongoose` | MongoDB ODM và transaction/session |
| `firebase-admin` | Verify Firebase ID token từ Flutter |
| `ioredis` | Redis client |
| `@aws-sdk/client-s3` | Kết nối R2 bằng S3-compatible API |
| `@aws-sdk/s3-request-presigner` | Tạo presigned upload/download URL |
| `octokit` | GitHub App, installation và GitHub REST API |
| `@nestjs/swagger` | OpenAPI/Swagger |
| `@nestjs/throttler` | Rate limiting |
| `@nestjs/terminus` | Health checks |
| `helmet`, `compression` | Security headers và response compression |
| `nestjs-pino` | Structured logging |
| `mongodb-memory-server` | MongoDB tạm thời cho integration tests |

Không thêm package chỉ vì “có thể sẽ dùng”. Danh sách trên phải có use case rõ ràng trong Planner.

---

## 5. Cấu trúc thư mục sau phần config

### Cách nhanh: một lệnh tạo cấu trúc

Trong PowerShell, chạy:

```powershell
cd D:\code\Planner\planner-backend
npm run setup:structure
```

Script `scripts/setup-structure.cjs` chạy trực tiếp bằng Node, không cần Bash. Lệnh tạo các thư mục và file còn thiếu trong cây bên dưới, đồng thời bỏ qua mọi file đã tồn tại (kể cả `.env`). Muốn xem trước, chạy `npm run setup:structure -- --dry-run`.

Đây là **khung thư mục**, chưa phải backend đã cấu hình xong. Module và controller có skeleton NestJS; các file constants, HTTP, environment validation và Redis lifecycle có ghi chú để điền theo các mục tiếp theo. Chưa kết nối dịch vụ hoặc đăng ký các module mới vào `AppModule`.

### Cách thủ công bằng Nest CLI

Chạy các lệnh dưới đây **trong thư mục `D:\code\Planner\planner-backend`**, không phải thư mục `docs`. Đây là bước tạo các module hạ tầng và thư mục nền tảng; script ở mục 5.1 dùng riêng cho các module nghiệp vụ như `tasks`, `topics`.

Tạo thư mục bằng Nest CLI và Bash (dùng Git Bash trên Windows):

```bash
nest generate module infrastructure/database --no-spec
nest generate module infrastructure/firebase --no-spec
nest generate module infrastructure/redis --no-spec
nest generate module infrastructure/storage --no-spec
nest generate module infrastructure/github --no-spec
nest generate module modules/health --no-spec
nest generate controller modules/health --no-spec

mkdir -p \
  src/common/auth \
  src/common/constants \
  src/common/http \
  src/config \
  secrets
```

Đích cuối cùng:

```text
planner-backend/
├── scripts/
│   ├── setup-structure.cjs           # tạo nhanh cấu trúc phần 5 bằng Node
│   ├── generate-module.cjs           # lệnh npm chọn Git Bash trên Windows
│   └── generate-module.sh            # generator module nghiệp vụ
├── secrets/                         # local only, tuyệt đối không commit
├── src/
│   ├── common/
│   │   ├── auth/
│   │   │   ├── authenticated-user.type.ts
│   │   │   ├── current-user.decorator.ts
│   │   │   ├── firebase-auth.guard.ts
│   │   │   └── public.decorator.ts
│   │   ├── constants/
│   │       ├── app.constants.ts
│   │       ├── environment.constants.ts
│   │       └── injection-tokens.constants.ts
│   │   └── http/
│   │       ├── request-id.util.ts
│   │       └── request-response-logging.interceptor.ts
│   ├── config/
│   │   └── environment.validation.ts
│   ├── infrastructure/
│   │   ├── database/database.module.ts
│   │   ├── firebase/firebase.module.ts
│   │   ├── github/github.module.ts
│   │   ├── redis/
│   │   │   ├── redis-lifecycle.service.ts
│   │   │   └── redis.module.ts
│   │   └── storage/storage.module.ts
│   ├── modules/
│   │   └── health/
│   │       ├── health.controller.ts
│   │       └── health.module.ts
│   ├── app.module.ts
│   └── main.ts
├── .env.example
├── .env
├── .editorconfig
├── .node-version
├── .nvmrc
├── nest-cli.json
├── package.json
└── tsconfig.json
```

### 5.1. Bộ Bash tool generate module

Planner dùng script Bash thay vì lặp lại nhiều lệnh `nest generate`. Script đã được đặt tại [`planner-backend/scripts/generate-module.sh`](../../planner-backend/scripts/generate-module.sh). Bạn không cần tải hoặc sao chép file nữa.

`planner-backend/package.json` đã có command sau. File `generate-module.cjs` gọi Git Bash trên Windows và Bash trên Linux/macOS:

```json
{
  "scripts": {
    "generate:module": "node scripts/generate-module.cjs"
  }
}
```

Trong PowerShell hoặc Git Bash, chuyển vào backend trước:

```text
cd D:/code/Planner/planner-backend
```

Xem trước những file sẽ được tạo mà chưa ghi xuống ổ đĩa:

```bash
npm run generate:module -- tasks --dry-run
```

Tạo module thật:

```bash
npm run generate:module -- tasks
```

Tên module bắt buộc dùng `kebab-case`:

```bash
npm run generate:module -- task-comments
npm run generate:module -- workspace-members
```

Không dùng `TaskComments`, `task_comments` hoặc chuỗi chứa khoảng trắng. Script sẽ dừng ngay nếu tên không hợp lệ, nếu không chạy từ root NestJS hoặc nếu module đã tồn tại. Script tuyệt đối không ghi đè source code cũ.

Với lệnh `npm run generate:module -- tasks`, kết quả cơ bản là:

Ở lần chạy đầu tiên, script cũng tạo hai contract dùng chung nếu chúng chưa tồn tại và không bao giờ ghi đè chúng:

```text
src/common/domain/transaction-context.ts
src/common/application/unit-of-work.ts
```

```text
src/modules/tasks/
├── application/
│   └── use-cases/
│       └── create-task.use-case.ts
├── constants/
│   └── tasks.tokens.ts
├── domain/
│   ├── entities/task.entity.ts
│   └── repositories/task.repository.ts
├── infrastructure/
│   └── persistence/mongoose/
│       ├── schemas/task.schema.ts
│       └── tasks.mongo.repository.ts
├── presentation/
│   ├── controllers/tasks.controller.ts
│   └── dto/create-task.dto.ts
├── index.ts
└── tasks.module.ts
```

Generator chỉ tạo khung kiến trúc và field ví dụ `name`. Sau khi generate, phải thay field ví dụ bằng domain thật, bổ sung authorization và import module mới vào `src/app.module.ts`.

Generator **không tạo file test** (`*.spec.ts`, fixture, mock hoặc test scaffold). Test được viết riêng khi nghiệp vụ của module đã rõ, tránh sinh ra các test mẫu không có giá trị.

Ví dụ:

```typescript
import { TasksModule } from './modules/tasks/index.js';

@Module({
  imports: [TasksModule],
})
export class AppModule {}
```

Sau mỗi lần generate:

```bash
npm run format
npm run lint
npm test
npm run build
```

Bộ khung được thiết kế để giữ dependency direction:

```text
presentation -> application -> domain
infrastructure ---------> domain
```

- Controller chỉ nhận HTTP input và gọi use case.
- Use case phụ thuộc repository interface cùng injection token.
- Mongo repository triển khai interface của domain.
- Domain không import NestJS, Mongoose, HTTP DTO hoặc Firebase.
- Provider mặc định dùng singleton scope của NestJS; không tự viết `static getInstance()`.

---

## 6. Các file cấu hình ở root

### 6.1. `.nvmrc`

```text
22.19.0
```

### 6.2. `.node-version`

```text
22.19.0
```

Hai file giúp công cụ quản lý Node tự chọn đúng runtime. Khi nâng Node, sửa cả hai trong cùng pull request.

### 6.3. `.editorconfig`

```ini
root = true

[*]
charset = utf-8
end_of_line = lf
insert_final_newline = true
indent_style = space
indent_size = 2
trim_trailing_whitespace = true

[*.md]
trim_trailing_whitespace = false
```

### 6.4. Bổ sung `.gitignore`

Giữ nội dung NestJS tạo sẵn và bổ sung:

```gitignore
# Environment and secrets
.env
.env.*
!.env.example
secrets/*
!secrets/.gitkeep

# Runtime
logs/
*.log

# Test/runtime data
.mongodb-memory-server/
coverage/
postman-results/
*.private.postman_environment.json
```

Tạo placeholder:

```bash
touch secrets/.gitkeep
```

### 6.5. `.dockerignore`

```dockerignore
node_modules
dist
coverage
.git
.github
.env
.env.*
secrets
*.log
docs
```

### 6.6. Ranh giới deployment của các service

Backend không sở hữu manifest dùng để khởi tạo MongoDB hoặc Redis. Mô hình triển khai bắt buộc:

```text
planner-backend-dev  ──HTTPS/TLS──> planner-mongodb-dev
                    ──TLS────────> planner-redis-dev
                    ──HTTPS──────> Cloudflare R2
                    ──HTTPS──────> Firebase Admin APIs
                    ──HTTPS──────> GitHub APIs

planner-backend-prod ──HTTPS/TLS──> planner-mongodb-prod
                     ──TLS────────> planner-redis-prod
                     ──HTTPS──────> Cloudflare R2
                     ──HTTPS──────> Firebase Admin APIs
                     ──HTTPS──────> GitHub APIs
```

Mỗi môi trường phải dùng database, Redis namespace/instance và credential riêng. Không cho máy development kết nối production bằng credential production.

Yêu cầu cho MongoDB deployment:

- Chạy standalone và chuẩn bị index trước khi nhận request.
- Bật authentication và TLS.
- Tạo database/user riêng cho Planner theo nguyên tắc least privilege.
- Chỉ cho phép network của backend truy cập.
- Có backup và cơ chế restore đã được kiểm tra.
- URI được cấp qua secret của môi trường, không ghi vào image hoặc source code.

Yêu cầu cho Redis deployment:

- Bật authentication và TLS; production dùng URI `rediss://`.
- Không expose công khai ra Internet nếu có thể dùng private network.
- Dùng instance/database riêng hoặc key prefix riêng cho Planner.
- Có memory limit và eviction policy rõ ràng.
- Redis không phải nguồn dữ liệu chính; mất cache không được làm mất task/workspace.

Backend deployment chỉ cần hai contract:

```text
MONGODB_URI=<MongoDB deployment URI>
REDIS_URL=<Redis deployment URI>
```

Nếu service được triển khai trên cùng private network, dùng private DNS name. Nếu dùng managed service, cấu hình IP allowlist/private endpoint theo nhà cung cấp.

---

## 7. Environment contract

### 7.1. `.env.example`

```dotenv
# Application
NODE_ENV=development
APP_NAME=planner-backend
PORT=3000
API_PREFIX=api/v1
CORS_ORIGINS=http://localhost:3001,http://localhost:8080
SWAGGER_ENABLED=true
LOG_LEVEL=debug
HTTP_DIAGNOSTICS_ENABLED=true
HTTP_LOG_BODY=true
HTTP_LOG_BODY_MAX_CHARS=4000

# Rate limit
THROTTLE_TTL_MS=60000
THROTTLE_LIMIT=120

# MongoDB
MONGODB_URI=mongodb+srv://planner-app:replace-me@planner-mongodb-dev.example/planner?retryWrites=true&w=majority

# Redis
REDIS_URL=rediss://:replace-me@planner-redis-dev.example:6379

# Firebase Admin
FIREBASE_PROJECT_ID=your-firebase-project-id
GOOGLE_APPLICATION_CREDENTIALS=./secrets/firebase-service-account.json

# Cloudflare R2
R2_ACCOUNT_ID=your-cloudflare-account-id
R2_ACCESS_KEY_ID=your-r2-access-key-id
R2_SECRET_ACCESS_KEY=your-r2-secret-access-key
R2_BUCKET=planner-assets
R2_PRESIGNED_URL_TTL_SECONDS=900

# GitHub App
GITHUB_APP_ID=123456
GITHUB_PRIVATE_KEY_PATH=./secrets/github-app.private-key.pem
GITHUB_WEBHOOK_SECRET=replace-with-a-long-random-secret
```

Tạo `.env` local:

```bash
cp .env.example .env
```

Không commit `.env`, service-account JSON hoặc private key GitHub.

### 7.2. `src/common/constants/environment.constants.ts`

```typescript
export const ENV = {
  NODE_ENV: 'NODE_ENV',
  APP_NAME: 'APP_NAME',
  PORT: 'PORT',
  API_PREFIX: 'API_PREFIX',
  CORS_ORIGINS: 'CORS_ORIGINS',
  SWAGGER_ENABLED: 'SWAGGER_ENABLED',
  LOG_LEVEL: 'LOG_LEVEL',
  HTTP_DIAGNOSTICS_ENABLED: 'HTTP_DIAGNOSTICS_ENABLED',
  HTTP_LOG_BODY: 'HTTP_LOG_BODY',
  HTTP_LOG_BODY_MAX_CHARS: 'HTTP_LOG_BODY_MAX_CHARS',
  THROTTLE_TTL_MS: 'THROTTLE_TTL_MS',
  THROTTLE_LIMIT: 'THROTTLE_LIMIT',
  MONGODB_URI: 'MONGODB_URI',
  REDIS_URL: 'REDIS_URL',
  FIREBASE_PROJECT_ID: 'FIREBASE_PROJECT_ID',
  GOOGLE_APPLICATION_CREDENTIALS: 'GOOGLE_APPLICATION_CREDENTIALS',
  R2_ACCOUNT_ID: 'R2_ACCOUNT_ID',
  R2_ACCESS_KEY_ID: 'R2_ACCESS_KEY_ID',
  R2_SECRET_ACCESS_KEY: 'R2_SECRET_ACCESS_KEY',
  R2_BUCKET: 'R2_BUCKET',
  R2_PRESIGNED_URL_TTL_SECONDS: 'R2_PRESIGNED_URL_TTL_SECONDS',
  GITHUB_APP_ID: 'GITHUB_APP_ID',
  GITHUB_PRIVATE_KEY_PATH: 'GITHUB_PRIVATE_KEY_PATH',
  GITHUB_WEBHOOK_SECRET: 'GITHUB_WEBHOOK_SECRET',
} as const;

export type EnvironmentKey = (typeof ENV)[keyof typeof ENV];
```

Không gọi `process.env.SOMETHING` rải rác trong application code. Chỉ lớp configuration/provider được phép đọc environment.

### 7.3. `src/config/environment.validation.ts`

Planner dùng `class-validator` và `class-transformer` cho cả environment lẫn HTTP DTO. Không cài thêm một validation library thứ hai.

```typescript
import { Transform, Type, plainToInstance } from 'class-transformer';
import {
  IsBoolean,
  IsEnum,
  IsInt,
  IsNotEmpty,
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

  @IsString()
  @IsNotEmpty()
  GOOGLE_APPLICATION_CREDENTIALS!: string;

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

  @Type(() => Number)
  @IsInt()
  @IsPositive()
  GITHUB_APP_ID!: number;

  @IsString()
  @IsNotEmpty()
  GITHUB_PRIVATE_KEY_PATH!: string;

  @IsString()
  @MinLength(32)
  GITHUB_WEBHOOK_SECRET!: string;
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
  const environment = plainToInstance(
    EnvironmentVariables,
    rawEnvironment,
    {
      enableImplicitConversion: false,
      exposeDefaultValues: true,
    },
  );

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
```

Không bật `enableImplicitConversion` toàn cục vì chuỗi `'false'` có thể bị chuyển thành boolean sai nếu conversion quá rộng. Mỗi field số dùng `@Type(() => Number)` và boolean dùng transform tường minh.

Nếu một biến bắt buộc bị thiếu, backend phải dừng ngay. Không dùng fallback giả cho credential production.

### 7.4. `src/common/constants/app.constants.ts`

```typescript
export const APP = {
  DEFAULT_PORT: 3000,
  DEFAULT_API_PREFIX: 'api/v1',
  SWAGGER_PATH: 'api/docs',
  SWAGGER_JSON_PATH: 'api/docs-json',
  VERSION: '1.0',
  BODY_LIMIT: '2mb',
} as const;
```

Constants không phải dữ liệu đi từ bên ngoài vào nên không cần `class-validator`. `as const` và TypeScript chịu trách nhiệm giữ kiểu; `class-validator` chỉ dùng cho environment, DTO và những payload runtime cần kiểm tra.

### 7.5. `src/common/constants/injection-tokens.constants.ts`

```typescript
export const INJECTION_TOKENS = {
  FIREBASE_APP: Symbol('FIREBASE_APP'),
  FIREBASE_AUTH: Symbol('FIREBASE_AUTH'),
  REDIS: Symbol('REDIS'),
  R2_CLIENT: Symbol('R2_CLIENT'),
  GITHUB_APP: Symbol('GITHUB_APP'),
} as const;
```

Symbol token giúp tránh trùng tên provider và không phụ thuộc vào magic string.

---

## 8. Cấu hình MongoDB

### `src/infrastructure/database/database.module.ts`

```typescript
import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { MongooseModule } from '@nestjs/mongoose';
import { ENV } from '../../common/constants/environment.constants.js';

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
  exports: [MongooseModule],
})
export class DatabaseModule {}
```

`autoIndex` bị tắt ở production. Index production phải được quản lý có chủ đích bằng setup/migration script, không để mỗi instance tự tạo index khi startup.

---

## 9. Cấu hình Redis

### 9.1. `src/infrastructure/redis/redis-lifecycle.service.ts`

```typescript
import {
  Inject,
  Injectable,
  OnApplicationShutdown,
} from '@nestjs/common';
import type { Redis } from 'ioredis';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';

@Injectable()
export class RedisLifecycleService implements OnApplicationShutdown {
  constructor(
    @Inject(INJECTION_TOKENS.REDIS)
    private readonly redis: Redis,
  ) {}

  async onApplicationShutdown(): Promise<void> {
    if (this.redis.status !== 'end') {
      await this.redis.quit();
    }
  }
}
```

### 9.2. `src/infrastructure/redis/redis.module.ts`

```typescript
import { Global, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { Redis } from 'ioredis';
import { ENV } from '../../common/constants/environment.constants.js';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';
import { RedisLifecycleService } from './redis-lifecycle.service.js';

@Global()
@Module({
  imports: [ConfigModule],
  providers: [
    {
      provide: INJECTION_TOKENS.REDIS,
      inject: [ConfigService],
      useFactory: (config: ConfigService): Redis =>
        new Redis(config.getOrThrow<string>(ENV.REDIS_URL), {
          lazyConnect: true,
          maxRetriesPerRequest: 2,
          enableReadyCheck: true,
        }),
    },
    RedisLifecycleService,
  ],
  exports: [INJECTION_TOKENS.REDIS],
})
export class RedisModule {}
```

`lazyConnect` giúp việc tạo provider không tự mở kết nối. Health check hoặc service đầu tiên sử dụng Redis sẽ kết nối. Redis chưa được dùng làm nguồn dữ liệu chính.

---

## 10. Cấu hình Firebase Admin

Firebase phụ trách đăng nhập và phát hành Firebase ID token. Flutter gửi ID token đến Planner; backend xác minh token và tự kiểm tra quyền workspace/task trong MongoDB. Không gửi Google access token hoặc Google ID token trực tiếp vào guard dành cho Firebase ID token.

### 10.0. Chuẩn bị Firebase project và bật đăng nhập

1. Mở https://console.firebase.google.com/ và tạo/chọn project dành cho Planner development.
2. Vào **Project settings > General**, sao chép **Project ID** (không phải Project number hay tên hiển thị).
3. Vào **Authentication > Get started > Sign-in method**, bật **Google**, chọn support email rồi lưu.
4. Nếu dùng Flutter Web: vào **Authentication > Settings > Authorized domains**, thêm hostname frontend. Thêm `localhost` cho development nếu chưa có; project mới không mặc định có domain này. Domain đăng nhập là domain frontend, không phải tự động lấy hostname API backend.
5. Chỉ bật **Email/Password** trong development nếu cần luồng Postman ở mục 23.5; Google login của sản phẩm không bắt buộc bật provider này.

Planner hiện dùng MongoDB và R2 nên không cần tạo Firestore, Realtime Database hoặc Firebase Storage để dùng Authentication.

### 10.1. Tạo credential local

Trong Firebase Console:

1. Mở **Project settings**.
2. Chọn **Service accounts**.
3. Chọn **Generate new private key**.
4. Lưu file thành `secrets/firebase-service-account.json`.

Firebase khuyến nghị dùng Application Default Credentials thông qua `GOOGLE_APPLICATION_CREDENTIALS`. Không parse service-account JSON rồi nhét private key trực tiếp vào source code.

Đường dẫn đầy đủ trên máy development là `D:/code/Planner/planner-backend/secrets/firebase-service-account.json`. Đây là JSON **service account dành cho backend**, không phải `google-services.json` của Android.

Trong `planner-backend/.env`:

```dotenv
FIREBASE_PROJECT_ID=your-project-id
GOOGLE_APPLICATION_CREDENTIALS=./secrets/firebase-service-account.json
```

`FIREBASE_PROJECT_ID` phải cùng project với service account và ứng dụng Flutter. Đường dẫn tương đối được tính từ working directory của process; chạy backend tại `planner-backend`. Khi deploy Coolify, mount file JSON dưới dạng secret file và đặt biến này theo đường dẫn bên trong môi trường chạy, không dùng đường dẫn Windows.

So với cách tách biến ở project cũ:

| Biến cũ | Trường trong JSON service account |
|---|---|
| `FIREBASE_PROJECT_ID` | `project_id` |
| `FIREBASE_CLIENT_EMAIL` | `client_email` |
| `FIREBASE_PRIVATE_KEY` | `private_key` |

Hai cách cấp service-account credential đều hợp lệ. Guideline chọn file JSON nên không cần thêm `FIREBASE_CLIENT_EMAIL` và `FIREBASE_PRIVATE_KEY` vào `.env`. Không đưa JSON này hoặc private key cho frontend, không commit Git và không ghi log nội dung credential.

### 10.2. `src/infrastructure/firebase/firebase.module.ts`

```typescript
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
  exports: [
    INJECTION_TOKENS.FIREBASE_APP,
    INJECTION_TOKENS.FIREBASE_AUTH,
  ],
})
export class FirebaseModule {}
```

Luồng auth sau này:

```text
Flutter Google Sign-In
  -> Firebase trả ID token
  -> Flutter gửi Authorization: Bearer <firebase-id-token>
  -> NestJS FirebaseAuthGuard gọi firebaseAuth.verifyIdToken(token)
  -> Backend lấy firebaseUid/email đã verify
  -> Backend tìm hoặc tạo user MongoDB
```

Planner không phát hành password, access token hoặc refresh token riêng trong MVP.

### 10.3. Cấu hình Flutter Web / Android

Chạy trong **project Flutter**, không chạy trong `planner-backend`. Cần cài Flutter/Dart và Firebase CLI trước:

```powershell
npm install --global firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutter pub add firebase_core firebase_auth google_sign_in
flutterfire configure
```

Chọn cùng Firebase project ở mục 10.0 và các nền tảng cần dùng (Android/Web). FlutterFire tạo `lib/firebase_options.dart` chứa cấu hình client theo từng nền tảng. Nếu lệnh `flutterfire` không được nhận diện, thêm thư mục `bin` của Dart pub cache vào PATH rồi mở terminal mới.

Khởi tạo Firebase trong `lib/main.dart`, trước `runApp`:

```dart
WidgetsFlutterBinding.ensureInitialized();
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

Import `package:firebase_core/firebase_core.dart` và `firebase_options.dart` trong file này.

Với Android, kiểm tra `applicationId` của app khớp package name đã đăng ký trong Firebase. Từ thư mục `android` của project Flutter, chạy `./gradlew.bat signingReport` trong PowerShell, lấy SHA-1 của debug keystore rồi thêm tại **Project settings > General > Your apps > Android > SHA certificate fingerprints**. Khi phát hành, bổ sung fingerprint của chứng chỉ ký bản phát hành/App signing tương ứng. Sau thay đổi, chạy lại `flutterfire configure`; cập nhật `android/app/google-services.json` nếu cấu hình Google Sign-In yêu cầu.

### 10.4. API key phía frontend và ID token

Để xem cấu hình Web thủ công: **Project settings > General > Your apps > Web app > SDK setup and configuration > Config**. Nếu chưa có Web app, đăng ký bằng biểu tượng `</>` trước. Cấu hình gồm `apiKey`, `authDomain`, `projectId`, `appId` và các trường liên quan. Flutter nên lấy cấu hình qua FlutterFire thay vì tự chép từng giá trị.

`apiKey` nhận diện project khi client gọi Firebase; nó không phải service-account private key và không tự cấp quyền truy cập API Planner. Áp dụng API restrictions phù hợp cho key; backend luôn xác minh ID token và quyền người dùng.

Sau khi đăng nhập bằng Firebase, lấy token bằng Firebase Auth SDK:

```dart
final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
```

Chỉ gọi API cần đăng nhập khi có user/token, gửi `Authorization: Bearer <idToken>`. Không lưu cứng token vì SDK quản lý việc làm mới token. Backend dùng `verifyIdToken()`; việc kiểm tra token bị thu hồi cần chủ động dùng `verifyIdToken(token, true)` theo chính sách phiên, không được giả định `verifyIdToken(token)` đã kiểm tra thu hồi. Không dùng role/actorId do client tự gửi để cấp quyền Planner.

### 10.5. Checklist trước khi triển khai auth

- Backend có Project ID và JSON service account đọc được, thuộc đúng project.
- Google provider đã bật; Web có authorized domains; Android có package name và SHA-1 phù hợp.
- Flutter được cấu hình cùng project và đăng nhập nhận được Firebase ID token.
- API từ chối token sai, hết hạn hoặc thuộc project khác; kiểm tra quyền workspace sau khi xác minh identity.
- JSON private key chỉ ở backend; cấu hình Firebase client ở Flutter.
- `initializeApp()` thành công chưa chứng minh luồng đăng nhập hoặc quyền IAM đã hoạt động; cần kiểm tra end-to-end bằng token thật.

Hướng dẫn chính thức: https://firebase.google.com/docs/admin/setup ; https://firebase.google.com/docs/flutter/setup ; https://firebase.google.com/docs/auth/flutter/federated-auth ; https://firebase.google.com/docs/auth/admin/verify-id-tokens ; https://firebase.google.com/docs/auth/faq-and-troubleshooting ; https://firebase.google.com/docs/projects/api-keys

### 10.6. Global `FirebaseAuthGuard`, `@Public()` và `@CurrentUser()`

Để tránh phải gắn `@UseGuards(FirebaseAuthGuard)` lặp đi lặp lại trên từng controller/endpoint, Planner áp dụng chiến lược **Default-Deny + `@Public()` opt-out**:

- `FirebaseAuthGuard` được đăng ký làm `APP_GUARD` toàn cục trong `AppModule` (Mục 14).
- **Mặc định mọi route đều yêu cầu `Authorization: Bearer <firebase-id-token>`** hợp lệ.
- Chỉ những endpoint công khai (như `/health/live`, `/health/ready` hoặc webhook tự verify chữ ký) mới gắn `@Public()`.
- Các endpoint cần biết user hiện tại chỉ cần dùng parameter decorator `@CurrentUser()`.

#### A. `src/common/auth/authenticated-user.type.ts`

Định nghĩa kiểu dữ liệu chuẩn gắn vào `request.user` sau khi Firebase Admin xác minh ID token thành công:

```typescript
import type { Request } from 'express';

export type AuthenticatedUser = {
  firebaseUid: string;
  email: string | null;
  emailVerified: boolean;
  name: string | null;
  picture: string | null;
  signInProvider: string | null;
};

export type AuthenticatedRequest = Request & {
  user?: AuthenticatedUser;
};
```

#### B. `src/common/auth/public.decorator.ts`

```typescript
import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC_KEY = 'isPublic';

/**
 * Đánh dấu controller hoặc route handler không yêu cầu Firebase ID token.
 * Mọi route không gắn @Public() mặc định đều bị FirebaseAuthGuard bảo vệ.
 */
export const Public = (): MethodDecorator & ClassDecorator =>
  SetMetadata(IS_PUBLIC_KEY, true);
```

#### C. `src/common/auth/current-user.decorator.ts`

```typescript
import {
  createParamDecorator,
  ExecutionContext,
  UnauthorizedException,
} from '@nestjs/common';
import type {
  AuthenticatedRequest,
  AuthenticatedUser,
} from './authenticated-user.type.js';

/**
 * Lấy thông tin user đã được FirebaseAuthGuard xác minh từ HTTP request.
 * - @CurrentUser() user: AuthenticatedUser -> lấy toàn bộ object
 * - @CurrentUser('firebaseUid') uid: string -> lấy riêng một trường
 */
export const CurrentUser = createParamDecorator(
  <K extends keyof AuthenticatedUser>(
    field: K | undefined,
    context: ExecutionContext,
  ): AuthenticatedUser | AuthenticatedUser[K] => {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const user = request.user;

    if (!user) {
      throw new UnauthorizedException('Authenticated user not found');
    }

    return field ? user[field] : user;
  },
);
```

#### D. `src/common/auth/firebase-auth.guard.ts`

```typescript
import {
  CanActivate,
  ExecutionContext,
  Inject,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import type { Auth } from 'firebase-admin/auth';
import { INJECTION_TOKENS } from '../constants/injection-tokens.constants.js';
import type { AuthenticatedRequest } from './authenticated-user.type.js';
import { IS_PUBLIC_KEY } from './public.decorator.js';

@Injectable()
export class FirebaseAuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    @Inject(INJECTION_TOKENS.FIREBASE_AUTH)
    private readonly firebaseAuth: Auth,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    // 1. Cho phép đi qua ngay nếu route hoặc controller được gắn @Public().
    // Ưu tiên metadata ở cấp handler (method) trước, sau đó mới tới cấp class (controller).
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);

    if (isPublic) {
      return true;
    }

    // 2. Lấy Firebase ID token từ header Authorization: Bearer <token>.
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const token = this.extractBearerToken(request.headers.authorization);

    if (!token) {
      throw new UnauthorizedException('Missing Bearer Firebase ID token');
    }

    // 3. Xác minh chữ ký, hạn dùng và projectId bằng Firebase Admin SDK.
    try {
      const decodedToken = await this.firebaseAuth.verifyIdToken(token);

      request.user = {
        firebaseUid: decodedToken.uid,
        email: decodedToken.email ?? null,
        emailVerified: decodedToken.email_verified ?? false,
        name: typeof decodedToken.name === 'string' ? decodedToken.name : null,
        picture:
          typeof decodedToken.picture === 'string'
            ? decodedToken.picture
            : null,
        signInProvider: decodedToken.firebase?.sign_in_provider ?? null,
      };

      return true;
    } catch {
      // Không trả chi tiết lỗi nội bộ của Firebase SDK ra response để tránh lộ thông tin.
      throw new UnauthorizedException('Invalid or expired Firebase ID token');
    }
  }

  private extractBearerToken(
    authorizationHeader: string | string[] | undefined,
  ): string | null {
    const rawHeader = Array.isArray(authorizationHeader)
      ? authorizationHeader[0]
      : authorizationHeader;

    if (!rawHeader) {
      return null;
    }

    const [scheme, token, ...rest] = rawHeader.trim().split(/\s+/);
    if (
      rest.length > 0 ||
      !scheme ||
      !token ||
      scheme.toLowerCase() !== 'bearer'
    ) {
      return null;
    }

    return token;
  }
}
```

#### E. Cách dùng trong Controller

```typescript
import { Controller, Get } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import type { AuthenticatedUser } from '../../common/auth/authenticated-user.type.js';
import { CurrentUser } from '../../common/auth/current-user.decorator.js';
import { Public } from '../../common/auth/public.decorator.js';

@ApiTags('Example')
@ApiBearerAuth('firebase') // Khớp tên scheme 'firebase' trong Swagger main.ts
@Controller('example')
export class ExampleController {
  @Public()
  @Get('public-info')
  getPublicInfo(): { ok: true } {
    return { ok: true };
  }

  // Không cần @UseGuards(...) — FirebaseAuthGuard tự chạy toàn cục
  @Get('me')
  getMe(@CurrentUser() user: AuthenticatedUser): AuthenticatedUser {
    return user;
  }
}
```

> Lưu ý: `@Public()` chỉ bỏ qua kiểm tra đăng nhập cho route public; mọi endpoint nghiệp vụ khác đều mặc định bị khóa bởi `FirebaseAuthGuard` và vẫn phải tiếp tục kiểm tra quyền workspace/membership trong domain/use case (Phần III–IV).

---

## 11. Cấu hình Cloudflare R2

### `src/infrastructure/storage/storage.module.ts`

```typescript
import { Global, Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { S3Client } from '@aws-sdk/client-s3';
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
```

Nguyên tắc lưu file:

- Client không upload file nhị phân xuyên qua NestJS nếu không cần thiết.
- Backend kiểm tra quyền và tạo presigned URL ngắn hạn.
- Flutter upload trực tiếp lên R2.
- Backend lưu metadata `objectKey`, `fileName`, `mimeType`, `byteSize` trong collection `assets`.
- Backend không trả R2 access key cho client.

---

## 12. Cấu hình GitHub App

### 12.1. Tạo GitHub App

Trong GitHub:

1. Vào **Settings → Developer settings → GitHub Apps**.
2. Chọn **New GitHub App**.
3. Đặt callback URL cho môi trường local/development.
4. Cấp tối thiểu quyền đọc metadata và pull requests.
5. Chỉ đăng ký webhook thật sự sử dụng.
6. Generate private key và lưu tại `secrets/github-app.private-key.pem`.
7. Điền App ID và webhook secret vào `.env`.

Planner xác thực người dùng bằng Firebase và chỉ cần GitHub App installation để truy cập repository đã được owner cấp quyền. Vì vậy MVP chưa cần GitHub OAuth user flow hay Client Secret. Nếu sau này cần thao tác dưới danh tính GitHub của từng user, bổ sung OAuth như một feature riêng.

Một GitHub App installation có thể cấp quyền nhiều repository. Workspace chỉ lưu metadata:

```typescript
type WorkspaceRepository = {
  githubId: string;
  fullName: string;
  installationId: string;
};
```

Không lưu installation access token trong MongoDB. Octokit tạo token ngắn hạn khi cần.

### 12.2. `src/infrastructure/github/github.module.ts`

```typescript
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
```

Project sử dụng **ESM thuần** (`"type": "module"` trong `package.json` và `"module": "nodenext"` trong `tsconfig.json`), nên có thể static `import { App } from 'octokit'` trực tiếp ở đầu file mà không cần dynamic `import()`.

---

## 13. Health module

### 13.1. `src/modules/health/health.controller.ts`

```typescript
import { Controller, Get, Inject } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { InjectConnection } from '@nestjs/mongoose';
import type { Redis } from 'ioredis';
import type { Connection } from 'mongoose';
import { Public } from '../../common/auth/public.decorator.js';
import { INJECTION_TOKENS } from '../../common/constants/injection-tokens.constants.js';

@ApiTags('Health')
@Public()
@Controller('health')
export class HealthController {
  constructor(
    @InjectConnection()
    private readonly mongoConnection: Connection,
    @Inject(INJECTION_TOKENS.REDIS)
    private readonly redis: Redis,
  ) {}

  @Get('live')
  @ApiOperation({ summary: 'Kiểm tra process NestJS đang chạy' })
  live(): { status: 'ok'; timestamp: string } {
    return {
      status: 'ok',
      timestamp: new Date().toISOString(),
    };
  }

  @Get('ready')
  @ApiOperation({ summary: 'Kiểm tra MongoDB và Redis sẵn sàng' })
  async ready(): Promise<{
    status: 'ok';
    checks: { mongodb: 'up'; redis: 'up' };
    timestamp: string;
  }> {
    if (this.mongoConnection.readyState !== 1) {
      throw new Error('MongoDB is not ready');
    }

    if (this.redis.status === 'wait') {
      await this.redis.connect();
    }

    await this.redis.ping();

    return {
      status: 'ok',
      checks: {
        mongodb: 'up',
        redis: 'up',
      },
      timestamp: new Date().toISOString(),
    };
  }
}
```

Phần II sẽ thay `Error` bằng exception/health indicator chuẩn và chuẩn hóa error response. Ở phần config, controller này được giữ đơn giản để xác minh kết nối.

### 13.2. `src/modules/health/health.module.ts`

```typescript
import { Module } from '@nestjs/common';
import { HealthController } from './health.controller.js';

@Module({
  controllers: [HealthController],
})
export class HealthModule {}
```

---

## 13.3. HTTP request/response diagnostics

Mục tiêu của diagnostics:

- Mỗi request có một `x-correlation-id` để tìm toàn bộ log liên quan.
- Log method, URL, IP, user-agent, params, query và body khi debug.
- Log status code, response time và response body khi debug.
- Log exception kèm stack trace ở phía server.
- Không log authorization, cookie, password, token, secret hoặc private key.
- Không log toàn bộ binary/stream và không cho body log vượt giới hạn.

### A. Biến môi trường

```dotenv
HTTP_DIAGNOSTICS_ENABLED=true
HTTP_LOG_BODY=true
HTTP_LOG_BODY_MAX_CHARS=4000
```

Khuyến nghị production:

```dotenv
HTTP_DIAGNOSTICS_ENABLED=true
HTTP_LOG_BODY=false
HTTP_LOG_BODY_MAX_CHARS=2000
```

Production vẫn log request ID, method, URL, status, thời gian và error; chỉ tắt request/response body.

### B. `src/common/http/request-id.util.ts`

```typescript
import { randomUUID } from 'node:crypto';
import type { IncomingMessage, ServerResponse } from 'node:http';

const CORRELATION_ID_HEADER = 'x-correlation-id';
const VALID_CORRELATION_ID = /^[a-zA-Z0-9][a-zA-Z0-9._:-]{0,127}$/;

export function resolveRequestId(
  request: IncomingMessage,
  response: ServerResponse,
): string {
  const rawHeader = request.headers[CORRELATION_ID_HEADER];
  const candidate = Array.isArray(rawHeader) ? rawHeader[0] : rawHeader;
  const requestId =
    candidate && VALID_CORRELATION_ID.test(candidate)
      ? candidate
      : randomUUID();

  response.setHeader(CORRELATION_ID_HEADER, requestId);
  return requestId;
}
```

Không tin hoàn toàn correlation ID từ client. Chỉ nhận chuỗi đúng pattern và giới hạn 128 ký tự; nếu không hợp lệ thì backend tự sinh UUID.

### C. `src/common/http/request-response-logging.interceptor.ts`

```typescript
import {
  CallHandler,
  ExecutionContext,
  HttpException,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { Request, Response } from 'express';
import { PinoLogger } from 'nestjs-pino';
import type { Observable } from 'rxjs';
import { tap } from 'rxjs/operators';
import { ENV } from '../constants/environment.constants.js';

type RequestWithId = Request & {
  id?: string | number;
};

const SENSITIVE_FIELD =
  /password|passcode|token|authorization|cookie|secret|private.?key|credential/i;
const MAX_LOG_DEPTH = 5;

function sanitizeForLog(
  value: unknown,
  depth = 0,
  seen = new WeakSet<object>(),
): unknown {
  if (value === null || value === undefined) {
    return value;
  }

  if (
    typeof value === 'string' ||
    typeof value === 'number' ||
    typeof value === 'boolean'
  ) {
    return value;
  }

  if (typeof value === 'bigint') {
    return value.toString();
  }

  if (value instanceof Date) {
    return value.toISOString();
  }

  if (Buffer.isBuffer(value)) {
    return `[BINARY ${value.byteLength} bytes]`;
  }

  if (depth >= MAX_LOG_DEPTH) {
    return '[MAX_DEPTH]';
  }

  if (Array.isArray(value)) {
    return value.map((item) => sanitizeForLog(item, depth + 1, seen));
  }

  if (typeof value === 'object') {
    if (seen.has(value)) {
      return '[CIRCULAR]';
    }

    seen.add(value);

    const record = value as Record<string, unknown>;
    if (typeof record.pipe === 'function') {
      return '[STREAM]';
    }

    return Object.fromEntries(
      Object.entries(record).map(([key, childValue]) => [
        key,
        SENSITIVE_FIELD.test(key)
          ? '[REDACTED]'
          : sanitizeForLog(childValue, depth + 1, seen),
      ]),
    );
  }

  return String(value);
}

function limitLogValue(value: unknown, maxChars: number): unknown {
  const sanitized = sanitizeForLog(value);
  const serialized = JSON.stringify(sanitized);

  if (!serialized || serialized.length <= maxChars) {
    return sanitized;
  }

  return {
    truncated: true,
    originalLength: serialized.length,
    preview: serialized.slice(0, maxChars),
  };
}

function normalizeError(error: unknown): Record<string, unknown> {
  if (error instanceof Error) {
    return {
      name: error.name,
      message: error.message,
      stack: error.stack,
    };
  }

  return {
    value: sanitizeForLog(error),
  };
}

@Injectable()
export class RequestResponseLoggingInterceptor implements NestInterceptor {
  constructor(
    private readonly config: ConfigService,
    private readonly logger: PinoLogger,
  ) {
    this.logger.setContext(RequestResponseLoggingInterceptor.name);
  }

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    if (
      context.getType() !== 'http' ||
      !this.config.getOrThrow<boolean>(ENV.HTTP_DIAGNOSTICS_ENABLED)
    ) {
      return next.handle();
    }

    const http = context.switchToHttp();
    const request = http.getRequest<RequestWithId>();
    const response = http.getResponse<Response>();
    const startedAt = performance.now();
    const requestId = String(
      request.id ?? response.getHeader('x-correlation-id') ?? 'unknown',
    );
    const maxChars = this.config.getOrThrow<number>(
      ENV.HTTP_LOG_BODY_MAX_CHARS,
    );
    const logBody =
      this.config.getOrThrow<boolean>(ENV.HTTP_LOG_BODY) &&
      this.config.getOrThrow<string>(ENV.NODE_ENV) !== 'production';

    this.logger.info(
      {
        requestId,
        method: request.method,
        url: request.originalUrl,
        ip: request.ip,
        userAgent: request.get('user-agent'),
        params: limitLogValue(request.params, maxChars),
        query: limitLogValue(request.query, maxChars),
        body: logBody ? limitLogValue(request.body, maxChars) : undefined,
      },
      'HTTP request received',
    );

    return next.handle().pipe(
      tap({
        next: (responseBody: unknown) => {
          const durationMs = Number(
            (performance.now() - startedAt).toFixed(2),
          );
          response.setHeader('x-response-time-ms', durationMs.toString());

          this.logger.info(
            {
              requestId,
              method: request.method,
              url: request.originalUrl,
              statusCode: response.statusCode,
              durationMs,
              body: logBody
                ? limitLogValue(responseBody, maxChars)
                : undefined,
            },
            'HTTP response completed',
          );
        },
        error: (error: unknown) => {
          const durationMs = Number(
            (performance.now() - startedAt).toFixed(2),
          );
          const statusCode =
            error instanceof HttpException ? error.getStatus() : 500;

          if (!response.headersSent) {
            response.setHeader('x-response-time-ms', durationMs.toString());
          }

          this.logger.error(
            {
              requestId,
              method: request.method,
              url: request.originalUrl,
              statusCode,
              durationMs,
              error: normalizeError(error),
            },
            'HTTP request failed',
          );
        },
      }),
    );
  }
}
```

Interceptor chỉ quan sát dữ liệu để ghi log, không thay đổi response body trả về client.

### D. Log mẫu

Request:

```json
{
  "level": 30,
  "requestId": "f45ea716-849d-493e-a452-cc02aef7304c",
  "method": "POST",
  "url": "/api/v1/tasks",
  "params": {},
  "query": {},
  "body": {
    "title": "Configure Firebase",
    "idToken": "[REDACTED]"
  },
  "msg": "HTTP request received"
}
```

Response:

```json
{
  "level": 30,
  "requestId": "f45ea716-849d-493e-a452-cc02aef7304c",
  "method": "POST",
  "url": "/api/v1/tasks",
  "statusCode": 201,
  "durationMs": 28.42,
  "body": {
    "id": "6921dbb80ac77de41c63f8a4",
    "key": "PLN-1"
  },
  "msg": "HTTP response completed"
}
```

Error:

```json
{
  "level": 50,
  "requestId": "f45ea716-849d-493e-a452-cc02aef7304c",
  "method": "POST",
  "url": "/api/v1/tasks",
  "statusCode": 400,
  "durationMs": 4.17,
  "error": {
    "name": "BadRequestException",
    "message": "Validation failed"
  },
  "msg": "HTTP request failed"
}
```

---

## 14. Root AppModule

Thay toàn bộ `src/app.module.ts`:

```typescript
import { Module } from '@nestjs/common';
import { ConfigModule, ConfigService } from '@nestjs/config';
import { APP_GUARD, APP_INTERCEPTOR } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { LoggerModule } from 'nestjs-pino';
import { FirebaseAuthGuard } from './common/auth/firebase-auth.guard.js';
import { ENV } from './common/constants/environment.constants.js';
import { resolveRequestId } from './common/http/request-id.util.js';
import { RequestResponseLoggingInterceptor } from './common/http/request-response-logging.interceptor.js';
import { validateEnvironment } from './config/environment.validation.js';
import { DatabaseModule } from './infrastructure/database/database.module.js';
import { FirebaseModule } from './infrastructure/firebase/firebase.module.js';
import { GithubModule } from './infrastructure/github/github.module.js';
import { RedisModule } from './infrastructure/redis/redis.module.js';
import { StorageModule } from './infrastructure/storage/storage.module.js';
import { HealthModule } from './modules/health/health.module.js';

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
    RedisModule,
    FirebaseModule,
    StorageModule,
    GithubModule,
    HealthModule,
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
  ],
})
export class AppModule {}
```

`ThrottlerGuard` được đặt trước `FirebaseAuthGuard` để chặn request flood trước khi tốn chi phí verify Firebase ID token. Nhờ đăng ký `FirebaseAuthGuard` làm `APP_GUARD`, mọi route mới mặc định đều yêu cầu token; các endpoint public như `HealthController` chỉ cần gắn `@Public()`.

`pino-pretty` chỉ được tham chiếu ở development, vì vậy cài thêm:

```bash
npm install --save-dev pino-pretty
```

---

## 15. Bootstrap `main.ts`

Thay toàn bộ `src/main.ts`:

```typescript
import { ClassSerializerInterceptor, ValidationPipe } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { NestFactory, Reflector } from '@nestjs/core';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import compression from 'compression';
import helmet from 'helmet';
import { Logger } from 'nestjs-pino';
import { APP } from './common/constants/app.constants.js';
import { ENV } from './common/constants/environment.constants.js';
import { AppModule } from './app.module.js';

async function bootstrap(): Promise<void> {
  const app = await NestFactory.create(AppModule, {
    bufferLogs: true,
  });

  const config = app.get(ConfigService);
  const logger = app.get(Logger);

  app.useLogger(logger);
  app.enableShutdownHooks();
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

  app.useGlobalInterceptors(
    new ClassSerializerInterceptor(app.get(Reflector)),
  );

  if (config.getOrThrow<boolean>(ENV.SWAGGER_ENABLED)) {
    const swaggerConfig = new DocumentBuilder()
      .setTitle('Planner API')
      .setDescription('REST API cho Planner')
      .setVersion(APP.VERSION)
      .addBearerAuth(
        {
          type: 'http',
          scheme: 'bearer',
          bearerFormat: 'Firebase ID token',
        },
        'firebase',
      )
      .build();

    const document = SwaggerModule.createDocument(app, swaggerConfig);
    SwaggerModule.setup(APP.SWAGGER_PATH, app, document, {
      jsonDocumentUrl: APP.SWAGGER_JSON_PATH,
      swaggerOptions: {
        persistAuthorization: true,
      },
    });
  }

  const port = config.get<number>(ENV.PORT, APP.DEFAULT_PORT);
  await app.listen(port, '0.0.0.0');

  logger.log(
    `Planner API running at http://localhost:${port}/${config.get<string>(ENV.API_PREFIX)}`,
  );
}

void bootstrap();
```

Lưu ý: nếu TypeScript báo lỗi default import cho `compression`, đảm bảo `esModuleInterop: true` trong `tsconfig.json`.

---

## 16. TypeScript strict & ESM configuration

Project chạy **ES Modules (ESM)** với `"type": "module"` trong `package.json`, `sourceType: 'module'` trong `eslint.config.mjs`, và mọi relative import trong file `.ts` bắt buộc có đuôi `.js` (ví dụ `import { AppModule } from './app.module.js'`).

Kiểm tra `tsconfig.json` có các lựa chọn quan trọng sau:

```json
{
  "compilerOptions": {
    "module": "nodenext",
    "moduleResolution": "nodenext",
    "resolvePackageJsonExports": true,
    "isolatedModules": true,
    "declaration": true,
    "removeComments": true,
    "emitDecoratorMetadata": true,
    "experimentalDecorators": true,
    "allowSyntheticDefaultImports": true,
    "esModuleInterop": true,
    "target": "ES2023",
    "sourceMap": true,
    "outDir": "./dist",
    "baseUrl": "./",
    "incremental": true,
    "skipLibCheck": true,
    "strict": true,
    "strictNullChecks": true,
    "noImplicitAny": true,
    "strictBindCallApply": true,
    "forceConsistentCasingInFileNames": true,
    "noFallthroughCasesInSwitch": true,
    "noUncheckedIndexedAccess": true
  }
}
```

Không tắt strict mode để chữa lỗi nhanh. Type error phải được sửa tại nguồn.

---

## 17. Scripts & cấu hình ESM trong `package.json`

Đảm bảo `package.json` khai báo `"type": "module"`, cấu hình Jest `useESM: true`, và có các scripts sau:

```json
{
  "type": "module",
  "scripts": {
    "build": "nest build",
    "format": "prettier --write \"src/**/*.ts\" \"test/**/*.ts\"",
    "start": "nest start",
    "start:dev": "nest start --watch",
    "start:debug": "nest start --debug --watch",
    "start:prod": "node dist/main",
    "lint": "eslint \"{src,apps,libs,test}/**/*.ts\" --fix",
    "test": "cross-env NODE_OPTIONS=--experimental-vm-modules jest",
    "test:watch": "cross-env NODE_OPTIONS=--experimental-vm-modules jest --watch",
    "test:cov": "cross-env NODE_OPTIONS=--experimental-vm-modules jest --coverage",
    "test:debug": "cross-env NODE_OPTIONS=--experimental-vm-modules node --inspect-brk node_modules/jest/bin/jest.js --runInBand",
    "test:e2e": "cross-env NODE_OPTIONS=--experimental-vm-modules jest --config ./test/jest-e2e.json",
    "check": "npm run lint && npm run test && npm run build"
  }
}
```

Không tự sửa dependency versions bằng tay trong `package-lock.json`.

---

## 18. Chạy lần đầu

### Bước 1 — Xác nhận các service development đã được deploy

Bạn phải có sẵn:

```text
MongoDB development URI
Redis development URI
Firebase development project/service account
Cloudflare R2 development bucket/token
GitHub App development credentials
```

Kiểm tra DNS và port bằng hostname thật của môi trường development:

```bash
nslookup planner-mongodb-dev.example
curl --verbose --connect-timeout 5 telnet://planner-redis-dev.example:6379
```

Với MongoDB Atlas dùng SRV record, kiểm tra bằng:

```bash
nslookup -type=SRV _mongodb._tcp.planner-mongodb-dev.example
```

Các hostname trên chỉ là ví dụ. Không ghi credential trực tiếp vào command vì shell history có thể lưu lại.

### Bước 2 — Chuẩn bị credentials

Đặt hai file local:

```text
secrets/firebase-service-account.json
secrets/github-app.private-key.pem
```

Sửa các placeholder trong `.env`.

Nếu chưa có Firebase/R2/GitHub thật, không xóa validation để chạy tạm. Có hai lựa chọn an toàn:

1. Tạo credential development thật với quyền tối thiểu.
2. Trong một commit riêng, bổ sung feature flags rõ ràng như `GITHUB_ENABLED=false`; schema và module phải cùng tôn trọng flag đó.

Không dùng chuỗi credential giả trong production.

### Bước 3 — Build

```bash
npm run build
```

### Bước 4 — Start development

```bash
npm run start:dev
```

### Bước 5 — Test health

```bash
curl --fail --silent --show-error http://localhost:3000/api/v1/health/live
curl --fail --silent --show-error http://localhost:3000/api/v1/health/ready
```

Kết quả readiness mong đợi:

```json
{
  "status": "ok",
  "checks": {
    "mongodb": "up",
    "redis": "up"
  },
  "timestamp": "2026-11-22T00:00:00.000Z"
}
```

### Bước 6 — Kiểm tra request/response diagnostics

```bash
curl --include \
  --header 'X-Correlation-Id: planner-local-debug-001' \
  http://localhost:3000/api/v1/health/live
```

Terminal chạy NestJS phải có hai log cùng `requestId=planner-local-debug-001`: một log request và một log response. Không được xuất hiện Authorization, token hoặc cookie nguyên bản.

Để kiểm tra backend tự sinh ID, gọi lại mà không truyền header:

```bash
curl --include http://localhost:3000/api/v1/health/live
```

### Bước 7 — Mở Swagger

```text
http://localhost:3000/api/docs
```

Swagger JSON:

```text
http://localhost:3000/api/docs-json
```

---

## 19. Các lỗi thường gặp

### `Environment validation failed`

Nguyên nhân: `.env` thiếu biến, sai kiểu hoặc vẫn chứa placeholder không hợp lệ.

Kiểm tra:

```bash
cat .env
```

Không gửi nội dung `.env` chứa secret lên issue, chat hoặc log.

### `MongooseServerSelectionError`

Kiểm tra theo thứ tự:

1. MongoDB deployment đang hoạt động.
2. DNS/SRV record resolve được từ máy chạy backend.
3. IP/private network của backend đã nằm trong allowlist.
4. Username/password và database name đúng.
5. TLS/CA và query options trong `MONGODB_URI` đúng với nhà cung cấp.
6. Replica set sẵn sàng nếu thao tác cần transaction.

### Redis `ECONNREFUSED`, timeout hoặc TLS error

Kiểm tra Redis deployment, private network/IP allowlist, hostname, port và password. Production phải ưu tiên `rediss://`. Nếu nhà cung cấp yêu cầu CA riêng, cấu hình TLS trong Redis provider thay vì tắt certificate verification.

### Firebase không tìm thấy credential

Kiểm tra đường dẫn:

```bash
test -f ./secrets/firebase-service-account.json && echo 'credential file exists'
printf '%s\n' "$GOOGLE_APPLICATION_CREDENTIALS"
```

`@nestjs/config` sẽ đưa giá trị trong `.env` vào process environment trước khi Firebase provider khởi tạo.

### GitHub báo private key không hợp lệ

- File phải là private key do GitHub App sinh ra.
- Không dùng public key.
- Không copy key qua một editor làm mất dòng header/footer.
- `GITHUB_PRIVATE_KEY_PATH` phải tính từ working directory của process.

### R2 trả `SignatureDoesNotMatch`

- Endpoint phải là `https://<ACCOUNT_ID>.r2.cloudflarestorage.com`.
- Region phải là `auto`.
- Access key và secret phải thuộc R2 API token có quyền đúng bucket.

---

## 20. Quality gate cho Phần I

Chạy theo thứ tự:

```bash
npm run format
npm run lint
npm test
npm run build
npm run start:dev
```

Ở terminal khác:

```bash
curl --fail --silent --show-error http://localhost:3000/api/v1/health/live
curl --fail --silent --show-error http://localhost:3000/api/v1/health/ready
```

Checklist nghiệm thu:

- [ ] Không có secret trong Git.
- [ ] `.env.example` có đủ tên biến nhưng không có credential thật.
- [ ] Environment sai làm startup thất bại với thông báo rõ ràng.
- [ ] MongoDB và Redis development được deploy độc lập và readiness trả về `up`.
- [ ] Firebase Admin khởi tạo đúng project development.
- [ ] Route không gắn `@Public()` tự động trả `401` khi thiếu hoặc sai Firebase ID token; `/health/live` và `/health/ready` gắn `@Public()` truy cập bình thường.
- [ ] R2 client dùng region `auto` và endpoint theo account ID.
- [ ] GitHub private key đọc từ file ngoài source tree.
- [ ] Swagger hiển thị health endpoints.
- [ ] Mọi request/response log cùng một correlation ID.
- [ ] Response có `X-Correlation-Id` và `X-Response-Time-Ms`.
- [ ] Logger che Authorization, cookie, password, token, secret và private key.
- [ ] Production đặt `HTTP_LOG_BODY=false`.
- [ ] Body log quá dài bị truncate thay vì ghi toàn bộ.
- [ ] `npm run lint`, `npm test`, `npm run build` đều thành công.

---

## 21. Quy tắc phải giữ cho các phần tiếp theo

1. Controller chỉ nhận HTTP input, gọi use case và trả output; không chứa business logic.
2. DTO chỉ làm validation/transport, không thay thế domain model.
3. Module không đọc trực tiếp collection do module khác sở hữu nếu có thể đi qua contract/service công khai.
4. Không dùng `any` để né TypeScript.
5. Không hardcode collection name, status, role, event hoặc environment key.
6. Không tin `userId`, `role` hoặc `workspaceId` từ client để cấp quyền.
7. Backend lấy identity từ Firebase token đã verify.
8. Mọi query task/workspace phải kiểm tra membership để chống cross-workspace data leak.
9. Không lưu raw Firebase token, GitHub access token hoặc private key vào MongoDB.
10. Mọi thay đổi task quan trọng phải ghi task update trong cùng transaction.

---

## 22. Pattern nền tảng và quản lý ghi dữ liệu cho module nghiệp vụ

Phần này là chuẩn bắt buộc khi bắt đầu code các module `workspaces`, `tasks`, `reviews` và `github-integrations`. Không tạo abstraction chỉ để "đủ pattern"; mỗi interface phải có ranh giới hoặc khả năng thay thế rõ ràng.

### 22.1. Pattern nào giải quyết việc gì?

| Pattern | Trách nhiệm trong Planner | Không dùng để |
|---|---|---|
| Repository | Tách use case/domain khỏi Mongoose | Bọc lại mọi lệnh MongoDB một cách máy móc |
| Adapter | Cô lập SDK GitHub, Firebase, R2 và service bên ngoài | Đưa business rule vào infrastructure |
| Strategy | Thay đổi thuật toán xác minh evidence theo loại | Thay thế một `if` đơn giản chỉ có một nhánh ổn định |
| State | Bảo vệ vòng đời và transition của task | Cho controller tự gán status |
| Cache-aside | Giảm query đọc đắt tiền | Làm nguồn dữ liệu chính hoặc che query MongoDB chưa tối ưu |
| Interceptor | Logging, correlation ID, timing và response concern | Chứa authorization, transaction hoặc business logic |
| Unit of Work | Gom nhiều MongoDB write vào một transaction | Biến mọi single-document update thành transaction |

Dependency direction bắt buộc:

```text
presentation -> application -> domain
infrastructure -----------> domain/application ports
```

Domain không được import NestJS, Mongoose, Octokit, Redis hoặc HTTP DTO.

### 22.2. State Pattern cho vòng đời task

Không nhận một status từ client rồi ghi thẳng xuống MongoDB. Domain entity phải quyết định transition nào hợp lệ.

#### `src/modules/tasks/domain/enums/task-status.enum.ts`

```typescript
export enum TaskStatus {
  TODO = 'todo',
  IN_PROGRESS = 'in_progress',
  IN_REVIEW = 'in_review',
  DONE = 'done',
}
```

#### `src/modules/tasks/domain/errors/invalid-task-transition.error.ts`

```typescript
import { TaskStatus } from '../enums/task-status.enum.js';

export class InvalidTaskTransitionError extends Error {
  constructor(current: TaskStatus, next: TaskStatus) {
    super(`Cannot move task from ${current} to ${next}`);
    this.name = InvalidTaskTransitionError.name;
  }
}
```

#### `src/modules/tasks/domain/entities/task.entity.ts`

```typescript
import { InvalidTaskTransitionError } from '../errors/invalid-task-transition.error.js';
import { TaskStatus } from '../enums/task-status.enum.js';

const ALLOWED_TRANSITIONS: Readonly<Record<TaskStatus, readonly TaskStatus[]>> = {
  [TaskStatus.TODO]: [TaskStatus.IN_PROGRESS],
  [TaskStatus.IN_PROGRESS]: [
    TaskStatus.IN_REVIEW,
  ],
  [TaskStatus.IN_REVIEW]: [TaskStatus.IN_PROGRESS, TaskStatus.DONE],
  [TaskStatus.DONE]: [TaskStatus.IN_PROGRESS],
};

export type TaskEntityProps = {
  id: string;
  workspaceId: string;
  title: string;
  status: TaskStatus;
  version: number;
  createdAt: Date;
  updatedAt: Date;
};

export class TaskEntity {
  constructor(private readonly props: TaskEntityProps) {}

  get id(): string {
    return this.props.id;
  }

  get workspaceId(): string {
    return this.props.workspaceId;
  }

  get title(): string {
    return this.props.title;
  }

  get status(): TaskStatus {
    return this.props.status;
  }

  get version(): number {
    return this.props.version;
  }

  get updatedAt(): Date {
    return this.props.updatedAt;
  }

  transitionTo(next: TaskStatus, now = new Date()): void {
    const allowed = ALLOWED_TRANSITIONS[this.props.status];
    if (!allowed.includes(next)) {
      throw new InvalidTaskTransitionError(this.props.status, next);
    }

    this.props.status = next;
    this.props.updatedAt = now;
  }
}
```

Đây chỉ là guard về cạnh chuyển trạng thái, chưa đủ để cấp quyền hoặc hoàn tất workflow. Controller sản phẩm gọi command start/submit/review/reopen ở mục 32–33, kèm summary, expectedVersion và evidence nếu cần. Use case kiểm actor, snapshot và transaction trước khi gọi entity; không expose setter status tùy ý. Cạnh done → in_progress chỉ dành cho owner reopen có lý do.

### 22.3. Contract transaction không phụ thuộc Mongoose

Application và domain không được import `ClientSession`. Tạo một transaction context opaque:

#### `src/common/domain/transaction-context.ts`

```typescript
export interface TransactionContext {
  readonly nativeSession: unknown;
}
```

#### `src/common/application/unit-of-work.ts`

```typescript
import type { TransactionContext } from '../domain/transaction-context.js';

export interface UnitOfWork {
  execute<T>(
    work: (context: TransactionContext) => Promise<T>,
  ): Promise<T>;
}
```

Thêm token vào `src/common/constants/injection-tokens.constants.ts`:

```typescript
export const INJECTION_TOKENS = {
  FIREBASE_APP: Symbol('FIREBASE_APP'),
  FIREBASE_AUTH: Symbol('FIREBASE_AUTH'),
  REDIS: Symbol('REDIS'),
  R2_CLIENT: Symbol('R2_CLIENT'),
  GITHUB_APP: Symbol('GITHUB_APP'),
  UNIT_OF_WORK: Symbol('UNIT_OF_WORK'),
  APPLICATION_CACHE: Symbol('APPLICATION_CACHE'),
  GITHUB_GATEWAY: Symbol('GITHUB_GATEWAY'),
} as const;
```

Feature token tiếp tục nằm trong module sở hữu. Cập nhật `src/modules/tasks/constants/tasks.tokens.ts`:

```typescript
export const TASKS_TOKENS = {
  REPOSITORY: Symbol('TASKS_REPOSITORY'),
  UPDATE_REPOSITORY: Symbol('TASK_UPDATES_REPOSITORY'),
  EVIDENCE_VERIFIERS: Symbol('TASK_EVIDENCE_VERIFIERS'),
} as const;
```

### 22.4. Repository Pattern

Repository contract thuộc domain. Nó dùng entity và transaction context, không trả về Mongoose document.

#### `src/modules/tasks/domain/repositories/task.repository.ts`

```typescript
import type { TransactionContext } from '../../../../common/domain/transaction-context.js';
import type { TaskEntity } from '../entities/task.entity.js';
import type { TaskStatus } from '../enums/task-status.enum.js';

export type WorkspaceBoardTaskView = {
  id: string;
  title: string;
  status: TaskStatus;
};

export type WorkspaceBoardView = {
  workspaceId: string;
  tasks: WorkspaceBoardTaskView[];
};

export interface TaskRepository {
  findById(
    taskId: string,
    transaction?: TransactionContext,
  ): Promise<TaskEntity | null>;

  save(
    task: TaskEntity,
    transaction?: TransactionContext,
  ): Promise<void>;

  getWorkspaceBoard(workspaceId: string): Promise<WorkspaceBoardView>;
}
```

#### `src/modules/tasks/domain/repositories/task-update.repository.ts`

```typescript
import type { TransactionContext } from '../../../../common/domain/transaction-context.js';
import type { TaskStatus } from '../enums/task-status.enum.js';

export type AppendTaskUpdateInput = {
  taskId: string;
  workspaceId: string;
  actorId: string;
  previousStatus: TaskStatus;
  nextStatus: TaskStatus;
  createdAt: Date;
};

export interface TaskUpdateRepository {
  append(
    input: AppendTaskUpdateInput,
    transaction: TransactionContext,
  ): Promise<void>;
}
```

Mongo implementation mới được phép biết `ClientSession`:

#### `src/modules/tasks/infrastructure/persistence/mongoose/tasks.mongo.repository.ts`

```typescript
import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import type { ClientSession, Model } from 'mongoose';
import type { TransactionContext } from '../../../../../common/domain/transaction-context.js';
import { TaskEntity } from '../../../domain/entities/task.entity.js';
import type {
  TaskRepository,
  WorkspaceBoardView,
} from '../../../domain/repositories/task.repository.js';
import {
  TaskMongoDocument,
  type TaskDocument,
} from './schemas/task.schema.js';

function getSession(
  transaction?: TransactionContext,
): ClientSession | undefined {
  return transaction?.nativeSession as ClientSession | undefined;
}

@Injectable()
export class TasksMongoRepository implements TaskRepository {
  constructor(
    @InjectModel(TaskMongoDocument.name)
    private readonly model: Model<TaskDocument>,
  ) {}

  async findById(
    taskId: string,
    transaction?: TransactionContext,
  ): Promise<TaskEntity | null> {
    const query = this.model.findById(taskId).lean();
    const session = getSession(transaction);
    if (session) query.session(session);

    const document = await query.exec();
    if (!document) return null;

    return new TaskEntity({
      id: document._id.toString(),
      workspaceId: document.workspaceId.toString(),
      title: document.title,
      status: document.status,
      version: document.version,
      createdAt: document.createdAt,
      updatedAt: document.updatedAt,
    });
  }

  async save(
    task: TaskEntity,
    transaction?: TransactionContext,
  ): Promise<void> {
    const result = await this.model.updateOne(
      { _id: task.id, version: task.version },
      {
        $set: {
          status: task.status,
          updatedAt: task.updatedAt,
        },
        $inc: { version: 1 },
      },
      { session: getSession(transaction) },
    );

    if (result.matchedCount !== 1) {
      throw new Error('Task was changed by another request');
    }
  }

  async getWorkspaceBoard(workspaceId: string): Promise<WorkspaceBoardView> {
    const documents = await this.model
      .find({ workspaceId })
      .select({ title: 1, status: 1 })
      .sort({ createdAt: 1 })
      .lean()
      .exec();

    return {
      workspaceId,
      tasks: documents.map((document) => ({
        id: document._id.toString(),
        title: document.title,
        status: document.status,
      })),
    };
  }
}
```

`version` cung cấp optimistic concurrency. Sau khi lưu thành công, nếu entity tiếp tục được dùng trong cùng request thì repository cần trả về version mới hoặc entity cần tăng version; không tái sử dụng version cũ để save lần hai.

### 22.5. Ghi dữ liệu trên MongoDB standalone

Compose local và Coolify dùng MongoDB standalone, không có transaction nhiều document.
Dùng một tiến trình NestJS. Các lệnh đi qua [MongoUnitOfWorkService](../../planner-backend/src/infrastructure/database/mongo-unit-of-work.service.ts) lần lượt thực thi trong tiến trình này. Khi lệnh gặp lỗi, service chạy ngược các bước bù trừ đã đăng ký. Nếu tiến trình bị ngắt, cần đối soát các thay đổi workspace nhiều bước.

1. Cấp mã task bằng phép tăng nguyên tử trên workspace. Số đã cấp có thể bị bỏ qua nếu insert lỗi.
2. Khi đổi task, so khớp workspace, ID và version. Cập nhật trạng thái cùng `pendingHistory` trong một lần ghi document.
3. Đồng bộ lịch sử bằng upsert theo ID cố định rồi gỡ `pendingHistory`. Khởi động lại hoặc đọc task theo ID sẽ thử lại các bản ghi còn chờ. Xem [repository](../../planner-backend/src/modules/tasks/infrastructure/mongoose-tasks.repository.ts).
4. Không phụ thuộc Redis để đảm bảo tính duy nhất. Dùng unique index và kiểm tra version. Chạy `npm run test:e2e -- --runInBand` để thử luồng ghi, nộp duyệt, mở lại và phục hồi lịch sử trên MongoDB standalone.

### 22.6. Cache-aside với Redis

MongoDB lưu dữ liệu nghiệp vụ. Redis phục vụ dữ liệu phụ có thể tạo lại.

| Lưu trong MongoDB | Dùng Redis |
|---|---|
| Task + task update/history | Cache kết quả đọc tốn kém |
| Review + task status | Rate limit |
| Workspace + initial owner membership | Idempotency key của webhook |
| Asset metadata + task attachment metadata | Cache GitHub metadata có TTL |

Ghi MongoDB thành công trước khi invalidate cache.

#### `src/common/cache/cache-keys.ts`

```typescript
export const CACHE_KEYS = {
  task: (taskId: string) => `planner:v1:task:${taskId}`,
  workspaceBoard: (workspaceId: string) =>
    `planner:v1:workspace:${workspaceId}:board`,
  githubRepository: (repositoryId: string) =>
    `planner:v1:github:repository:${repositoryId}`,
} as const;
```

#### `src/common/cache/application-cache.port.ts`

```typescript
export interface ApplicationCache {
  getOrLoad<T>(
    key: string,
    ttlSeconds: number,
    loader: () => Promise<T>,
  ): Promise<T>;

  invalidate(...keys: string[]): Promise<void>;
}
```

#### `src/common/cache/redis-cache-aside.adapter.ts`

```typescript
import { Inject, Injectable, Logger } from '@nestjs/common';
import type { Redis } from 'ioredis';
import { INJECTION_TOKENS } from '../constants/injection-tokens.constants.js';
import type { ApplicationCache } from './application-cache.port.js';

@Injectable()
export class RedisCacheAsideAdapter implements ApplicationCache {
  private readonly logger = new Logger(RedisCacheAsideAdapter.name);

  constructor(
    @Inject(INJECTION_TOKENS.REDIS)
    private readonly redis: Redis,
  ) {}

  async getOrLoad<T>(
    key: string,
    ttlSeconds: number,
    loader: () => Promise<T>,
  ): Promise<T> {
    try {
      const cached = await this.redis.get(key);
      if (cached !== null) return JSON.parse(cached) as T;
    } catch (error) {
      this.logger.warn({ key, error }, 'Redis read failed; using MongoDB');
    }

    const value = await loader();

    try {
      await this.redis.set(key, JSON.stringify(value), 'EX', ttlSeconds);
    } catch (error) {
      this.logger.warn({ key, error }, 'Redis write failed; returning source data');
    }

    return value;
  }

  async invalidate(...keys: string[]): Promise<void> {
    if (keys.length === 0) return;

    try {
      await this.redis.del(...keys);
    } catch (error) {
      this.logger.warn({ keys, error }, 'Cache invalidation failed');
    }
  }
}
```

#### `src/common/cache/application-cache.module.ts`

```typescript
import { Module } from '@nestjs/common';
import { RedisModule } from '../../infrastructure/redis/redis.module.js';
import { INJECTION_TOKENS } from '../constants/injection-tokens.constants.js';
import { RedisCacheAsideAdapter } from './redis-cache-aside.adapter.js';

@Module({
  imports: [RedisModule],
  providers: [
    RedisCacheAsideAdapter,
    {
      provide: INJECTION_TOKENS.APPLICATION_CACHE,
      useExisting: RedisCacheAsideAdapter,
    },
  ],
  exports: [INJECTION_TOKENS.APPLICATION_CACHE],
})
export class ApplicationCacheModule {}
```

Import `ApplicationCacheModule` vào feature cần cache. Use case chỉ phụ thuộc `ApplicationCache`; Redis nằm sau adapter và có thể được thay thế mà không sửa business code.

#### Query use case dùng cache-aside

```typescript
import { Inject, Injectable } from '@nestjs/common';
import type { ApplicationCache } from '../../../../common/cache/application-cache.port.js';
import { CACHE_KEYS } from '../../../../common/cache/cache-keys.js';
import { INJECTION_TOKENS } from '../../../../common/constants/injection-tokens.constants.js';
import { TASKS_TOKENS } from '../../constants/tasks.tokens.js';
import type {
  TaskRepository,
  WorkspaceBoardView,
} from '../../domain/repositories/task.repository.js';

@Injectable()
export class GetWorkspaceBoardUseCase {
  private static readonly CACHE_TTL_SECONDS = 30;

  constructor(
    @Inject(INJECTION_TOKENS.APPLICATION_CACHE)
    private readonly cache: ApplicationCache,
    @Inject(TASKS_TOKENS.REPOSITORY)
    private readonly tasks: TaskRepository,
  ) {}

  execute(workspaceId: string): Promise<WorkspaceBoardView> {
    return this.cache.getOrLoad(
      CACHE_KEYS.workspaceBoard(workspaceId),
      GetWorkspaceBoardUseCase.CACHE_TTL_SECONDS,
      () => this.tasks.getWorkspaceBoard(workspaceId),
    );
  }
}
```

Chỉ cache query đã được đo là đọc nhiều hoặc aggregation tốn chi phí. Không cache command, không cache response phụ thuộc user bằng key chỉ chứa URL, và không đặt TTL bằng `0` cho dữ liệu nghiệp vụ.

TTL khởi đầu đề xuất:

| Dữ liệu | TTL |
|---|---:|
| Workspace board summary | 15–30 giây |
| Workspace metadata | 60 giây |
| GitHub repository metadata | 300 giây |
| Permission/membership | Không cache ở MVP hoặc TTL tối đa 15 giây |

### 22.7. Transaction use case và cache invalidation

Ví dụ thay đổi status phải cập nhật `tasks` và thêm `task_updates` trong cùng transaction. Redis chỉ bị gọi sau commit.

#### `src/modules/tasks/application/use-cases/change-task-status.use-case.ts`

```typescript
import { Inject, Injectable, NotFoundException } from '@nestjs/common';
import type { UnitOfWork } from '../../../../common/application/unit-of-work.js';
import type { ApplicationCache } from '../../../../common/cache/application-cache.port.js';
import { CACHE_KEYS } from '../../../../common/cache/cache-keys.js';
import { INJECTION_TOKENS } from '../../../../common/constants/injection-tokens.constants.js';
import { TASKS_TOKENS } from '../../constants/tasks.tokens.js';
import { TaskStatus } from '../../domain/enums/task-status.enum.js';
import type { TaskRepository } from '../../domain/repositories/task.repository.js';
import type { TaskUpdateRepository } from '../../domain/repositories/task-update.repository.js';

export type ChangeTaskStatusCommand = {
  taskId: string;
  workspaceId: string;
  actorId: string;
  nextStatus: TaskStatus;
};

@Injectable()
export class ChangeTaskStatusUseCase {
  constructor(
    @Inject(INJECTION_TOKENS.UNIT_OF_WORK)
    private readonly unitOfWork: UnitOfWork,
    @Inject(TASKS_TOKENS.REPOSITORY)
    private readonly tasks: TaskRepository,
    @Inject(TASKS_TOKENS.UPDATE_REPOSITORY)
    private readonly taskUpdates: TaskUpdateRepository,
    @Inject(INJECTION_TOKENS.APPLICATION_CACHE)
    private readonly cache: ApplicationCache,
  ) {}

  async execute(command: ChangeTaskStatusCommand): Promise<void> {
    await this.unitOfWork.execute(async (transaction) => {
      const task = await this.tasks.findById(command.taskId, transaction);
      if (!task || task.workspaceId !== command.workspaceId) {
        throw new NotFoundException('Task not found');
      }

      const previousStatus = task.status;
      const changedAt = new Date();
      task.transitionTo(command.nextStatus, changedAt);

      await this.tasks.save(task, transaction);
      await this.taskUpdates.append(
        {
          taskId: task.id,
          workspaceId: command.workspaceId,
          actorId: command.actorId,
          previousStatus,
          nextStatus: task.status,
          createdAt: changedAt,
        },
        transaction,
      );
    });

    await this.cache.invalidate(
      CACHE_KEYS.task(command.taskId),
      CACHE_KEYS.workspaceBoard(command.workspaceId),
    );
  }
}
```

Nếu MongoDB rollback, code không bao giờ chạy đến cache invalidation. Nếu MongoDB commit nhưng Redis tạm lỗi, dữ liệu chính vẫn đúng và cache cũ tự hết hạn theo TTL.

### 22.8. Adapter Pattern cho GitHub

Application chỉ biết gateway contract:

#### `src/modules/github-integrations/application/ports/github.gateway.ts`

```typescript
export type PullRequestSnapshot = {
  number: number;
  state: 'open' | 'closed';
  merged: boolean;
  authorLogin: string;
  headSha: string;
  htmlUrl: string;
};

export interface GitHubGateway {
  getPullRequest(input: {
    installationId: number;
    owner: string;
    repository: string;
    pullRequestNumber: number;
  }): Promise<PullRequestSnapshot>;
}
```

Infrastructure adapter chịu trách nhiệm chuyển dữ liệu Octokit sang contract nội bộ:

#### `src/modules/github-integrations/infrastructure/github/octokit-github.adapter.ts`

```typescript
import { Inject, Injectable } from '@nestjs/common';
import type { App } from 'octokit';
import { INJECTION_TOKENS } from '../../../../common/constants/injection-tokens.constants.js';
import type {
  GitHubGateway,
  PullRequestSnapshot,
} from '../../application/ports/github.gateway.js';

@Injectable()
export class OctokitGitHubAdapter implements GitHubGateway {
  constructor(
    @Inject(INJECTION_TOKENS.GITHUB_APP)
    private readonly githubApp: App,
  ) {}

  async getPullRequest(input: {
    installationId: number;
    owner: string;
    repository: string;
    pullRequestNumber: number;
  }): Promise<PullRequestSnapshot> {
    const octokit = await this.githubApp.getInstallationOctokit(
      input.installationId,
    );
    const { data } = await octokit.request(
      'GET /repos/{owner}/{repo}/pulls/{pull_number}',
      {
        owner: input.owner,
        repo: input.repository,
        pull_number: input.pullRequestNumber,
      },
    );

    return {
      number: data.number,
      state: data.state as 'open' | 'closed',
      merged: data.merged,
      authorLogin: data.user?.login ?? 'unknown',
      headSha: data.head.sha,
      htmlUrl: data.html_url,
    };
  }
}
```

Binding trong module:

```typescript
{
  provide: INJECTION_TOKENS.GITHUB_GATEWAY,
  useClass: OctokitGitHubAdapter,
}
```

Áp dụng cùng cách cho `FirebaseAuthGateway` và `ObjectStorageGateway` khi business use case cần gọi chúng. Không inject SDK trực tiếp vào use case.

### 22.9. Strategy Pattern cho evidence verification

#### `src/modules/tasks/application/strategies/evidence-verifier.strategy.ts`

```typescript
export enum EvidenceType {
  MANUAL = 'link',
  GITHUB_PULL_REQUEST = 'pull_request',
  IMAGE = 'image',
}

export type EvidenceInput = {
  type: EvidenceType;
  referenceUrl?: string;
  installationId?: number;
  owner?: string;
  repository?: string;
  pullRequestNumber?: number;
};

export type EvidenceVerificationResult = {
  valid: boolean;
  referenceUrl?: string;
  reason?: string;
};

export interface EvidenceVerifierStrategy {
  readonly type: EvidenceType;
  verify(input: EvidenceInput): Promise<EvidenceVerificationResult>;
}
```

#### Pull request strategy

```typescript
import { Inject, Injectable } from '@nestjs/common';
import { INJECTION_TOKENS } from '../../../../common/constants/injection-tokens.constants.js';
import type { GitHubGateway } from '../../../github-integrations/application/ports/github.gateway.js';
import {
  EvidenceType,
  type EvidenceInput,
  type EvidenceVerificationResult,
  type EvidenceVerifierStrategy,
} from './evidence-verifier.strategy.js';

@Injectable()
export class PullRequestEvidenceVerifier
  implements EvidenceVerifierStrategy
{
  readonly type = EvidenceType.GITHUB_PULL_REQUEST;

  constructor(
    @Inject(INJECTION_TOKENS.GITHUB_GATEWAY)
    private readonly github: GitHubGateway,
  ) {}

  async verify(
    input: EvidenceInput,
  ): Promise<EvidenceVerificationResult> {
    if (
      input.installationId === undefined ||
      !input.owner ||
      !input.repository ||
      input.pullRequestNumber === undefined
    ) {
      return { valid: false, reason: 'Missing pull request information' };
    }

    const pullRequest = await this.github.getPullRequest({
      installationId: input.installationId,
      owner: input.owner,
      repository: input.repository,
      pullRequestNumber: input.pullRequestNumber,
    });

    return {
      valid: true,
      referenceUrl: pullRequest.htmlUrl,
      // PR đã xác minh quyền/tồn tại; merged không quyết định done.
    };
  }
}
```

#### Manual review strategy

```typescript
import { Injectable } from '@nestjs/common';
import {
  EvidenceType,
  type EvidenceInput,
  type EvidenceVerificationResult,
  type EvidenceVerifierStrategy,
} from './evidence-verifier.strategy.js';

@Injectable()
export class ManualEvidenceVerifier implements EvidenceVerifierStrategy {
  readonly type = EvidenceType.MANUAL;

  verify(
    _input: EvidenceInput,
  ): Promise<EvidenceVerificationResult> {
    return Promise.resolve({
      valid: typeof _input.referenceUrl === 'string' &&
        /^https:\/\//i.test(_input.referenceUrl),
      reason: 'Link syntax only; the reviewer evaluates the actual result',
    });
  }
}
```

#### Strategy resolver

```typescript
import { Inject, Injectable } from '@nestjs/common';
import { TASKS_TOKENS } from '../../constants/tasks.tokens.js';
import type {
  EvidenceInput,
  EvidenceVerificationResult,
  EvidenceVerifierStrategy,
} from './evidence-verifier.strategy.js';

@Injectable()
export class EvidenceVerificationService {
  constructor(
    @Inject(TASKS_TOKENS.EVIDENCE_VERIFIERS)
    private readonly strategies: readonly EvidenceVerifierStrategy[],
  ) {}

  verify(input: EvidenceInput): Promise<EvidenceVerificationResult> {
    const strategy = this.strategies.find(
      (candidate) => candidate.type === input.type,
    );
    if (!strategy) {
      throw new Error(`Unsupported evidence type: ${input.type}`);
    }

    return strategy.verify(input);
  }
}
```

Đăng ký danh sách strategy tường minh:

```typescript
providers: [
  ManualEvidenceVerifier,
  PullRequestEvidenceVerifier,
  {
    provide: TASKS_TOKENS.EVIDENCE_VERIFIERS,
    inject: [ManualEvidenceVerifier, PullRequestEvidenceVerifier],
    useFactory: (
      manual: ManualEvidenceVerifier,
      pullRequest: PullRequestEvidenceVerifier,
    ): readonly EvidenceVerifierStrategy[] => [manual, pullRequest],
  },
  EvidenceVerificationService,
]
```

Không dùng discovery/reflection để tự tìm strategy ở MVP. Danh sách tường minh dễ đọc, dễ kiểm soát và ít magic hơn.

Input ở ví dụ là internal input sau khi use case kiểm tra evidence DTO discriminated union (image/link/pull_request), task scope và repository đã kết nối; không nhận installationId/owner/repository từ client rồi tin dùng. Ví dụ chưa có ImageEvidenceVerifier: triển khai thêm strategy kiểm asset đã finalize và thuộc task trước khi mở submission ảnh. MANUAL là tên class cũ cho link; nên đổi tên LinkEvidenceVerifier khi triển khai sản phẩm. `valid` chỉ chứng minh evidence có thể dùng để nộp, không phải reviewer đã approve.

### 22.10. Interceptor Pattern

`RequestResponseLoggingInterceptor` ở Phần I chính là implementation interceptor chuẩn của Planner. Interceptor được dùng cho concern cắt ngang:

- correlation ID;
- request/response diagnostics;
- response time và metrics;
- chuẩn hóa response envelope nếu API contract yêu cầu;
- timeout kỹ thuật.

Không dùng interceptor để:

- mở MongoDB transaction cho mọi request;
- kiểm tra workspace membership;
- đổi task status;
- gọi repository;
- invalidate cache theo nghiệp vụ.

Transaction phải bắt đầu trong application use case vì chỉ use case biết những write nào cần atomic. Cache invalidation cũng nằm sau transaction trong use case để key bị xóa đúng theo nghiệp vụ.

### 22.11. Provider binding của `TasksModule`

Module là composition root của feature:

```typescript
@Module({
  imports: [
    DatabaseModule,
    ApplicationCacheModule,
    GithubIntegrationsModule,
    MongooseModule.forFeature([
      { name: TaskMongoDocument.name, schema: TaskSchema },
      { name: TaskUpdateMongoDocument.name, schema: TaskUpdateSchema },
    ]),
  ],
  controllers: [TasksController],
  providers: [
    ChangeTaskStatusUseCase,
    GetWorkspaceBoardUseCase,
    ManualEvidenceVerifier,
    PullRequestEvidenceVerifier,
    EvidenceVerificationService,
    {
      provide: TASKS_TOKENS.EVIDENCE_VERIFIERS,
      inject: [ManualEvidenceVerifier, PullRequestEvidenceVerifier],
      useFactory: (
        manual: ManualEvidenceVerifier,
        pullRequest: PullRequestEvidenceVerifier,
      ): readonly EvidenceVerifierStrategy[] => [manual, pullRequest],
    },
    {
      provide: TASKS_TOKENS.REPOSITORY,
      useClass: TasksMongoRepository,
    },
    {
      provide: TASKS_TOKENS.UPDATE_REPOSITORY,
      useClass: TaskUpdatesMongoRepository,
    },
  ],
})
export class TasksModule {}
```

NestJS provider mặc định là singleton theo application process. Không thêm `static getInstance()` vào repository, adapter, strategy, cache service hoặc unit of work.

### 22.12. Generator và pattern

`generate-module.sh` tiếp tục chỉ tạo bộ khung chung gồm controller, DTO, use case, entity, repository contract, Mongo repository, schema và module. Repository được generate sẵn tham số `TransactionContext` tùy chọn để có thể tham gia Unit of Work. Script không tự tạo adapter hoặc strategy rỗng vì không phải module nào cũng cần chúng.

Sau khi generate:

1. Thêm State methods nếu entity có lifecycle.
2. Thêm Adapter khi feature gọi SDK/service bên ngoài.
3. Thêm Strategy khi có từ hai thuật toán cùng contract hoặc dự kiến mở rộng rõ ràng.
4. Dùng Unit of Work nếu use case ghi nhiều document/collection.
5. Chỉ thêm cache-aside sau khi xác định query đọc phù hợp.
6. Không generate test scaffold; test được viết theo nghiệp vụ thật.

---

## 23. Test API bằng Postman

Postman trong Planner dùng cho ba mục đích:

1. Debug request/response thủ công trong lúc phát triển.
2. Kiểm tra luồng API xuyên nhiều request bằng environment variables.
3. Chạy lại collection để phát hiện regression ở mức HTTP contract.

Ngoài Postman, dùng integration test mô phỏng gián đoạn giữa các bước ghi để kiểm tra khả năng phục hồi lịch sử và phát hiện ghi trùng.

### 23.1. File Postman chuẩn của Planner

Tải hai file companion:

- [`Planner.postman_collection.json`](https://chatgpt.com/library?file_id=libfile_d6f9498eb018819181d7b9dc4105bf69&account_id=personal)
- [`Planner.local.postman_environment.json`](https://chatgpt.com/library?file_id=libfile_2a6915812a488191bc228f95c9b8373b&account_id=personal)

Collection ban đầu chỉ chứa các request có thể chạy sau Phần I:

```text
Planner Backend
├── 00 - Health
│   ├── Liveness
│   └── Readiness
└── 01 - Authentication
    └── Firebase - Sign in development user
```

Không thêm request cho một endpoint chưa được implement. Khi hoàn thành module nào, thêm folder Postman của module đó trong cùng pull request.

### 23.2. Import collection và environment

Trong Postman:

1. Chọn **Import**.
2. Import `Planner.postman_collection.json`.
3. Import `Planner.local.postman_environment.json`.
4. Ở environment selector, chọn **Planner - Local**.
5. Kiểm tra `baseUrl` là `http://localhost:3000/api/v1`.

Nếu dùng Postman Web, cần Postman Desktop Agent để gọi backend chạy tại `localhost`.

Environment variables:

| Variable | Ví dụ | Sensitive | Mục đích |
|---|---|---:|---|
| `baseUrl` | `http://localhost:3000/api/v1` | Không | Prefix của Planner API |
| `maxResponseTimeMs` | `2000` | Không | Ngưỡng cảnh báo local |
| `firebaseWebApiKey` | để trống trong file chia sẻ | Không phải secret xác thực | Firebase Web API key của development project; giữ local theo quy ước Postman |
| `devEmail` | để trống trong file chia sẻ | Có | Tài khoản Firebase development |
| `devPassword` | để trống trong file chia sẻ | Có | Mật khẩu development |
| `firebaseIdToken` | do request sign-in tự điền | Có | Bearer token gửi tới backend |
| `firebaseRefreshToken` | do request sign-in tự điền | Có | Chỉ dùng khi bổ sung refresh flow |
| `firebaseUserId` | do request sign-in tự điền | Không | UID phục vụ debug |
| `correlationId` | tự sinh trước mỗi request | Không | Ghép Postman request với backend log |
| `workspaceId` | được lưu sau create workspace | Không | Chaining request |
| `taskId` | được lưu sau create task | Không | Chaining request |
| `reviewId` | được lưu sau create review | Không | Chaining request |
| `invalidObjectId` | `000000000000000000000000` | Không | Negative test |

Đánh dấu API key, password, ID token và refresh token là **secret/local value**. Không đặt secret thật vào shared value, collection JSON, screenshot, issue hoặc Git.

### 23.3. Khởi động backend trước khi test

Từ root `planner-backend`:

```bash
npm run build
npm run start:dev
```

Giữ terminal này mở để quan sát structured log. Mỗi request Postman phải có cùng `correlationId` ở:

- request header `X-Correlation-Id`;
- response header `X-Correlation-Id`;
- request log;
- response log.

### 23.4. Test health endpoints

Chạy theo thứ tự:

```text
00 - Health/Liveness
00 - Health/Readiness
```

`Liveness` phải xác minh:

- HTTP `200`;
- `Content-Type` là JSON;
- `status` bằng `ok`;
- `timestamp` parse được;
- response giữ nguyên correlation ID;
- response time dưới `maxResponseTimeMs` ở môi trường local.

`Readiness` phải xác minh thêm:

```json
{
  "status": "ok",
  "checks": {
    "mongodb": "up",
    "redis": "up"
  }
}
```

Nếu liveness thành công nhưng readiness thất bại, process NestJS đang chạy nhưng MongoDB hoặc Redis chưa sẵn sàng. Dùng correlation ID để tìm đúng log thay vì chỉ nhìn status code.

### 23.5. Lấy Firebase ID token trong Postman

**Luồng chuẩn của sản phẩm là Google-only:** đăng nhập từ Flutter Web/Android development, lấy Firebase ID token qua `currentUser.getIdToken()`, đặt vào local/secret value `firebaseIdToken` trong Postman; không gửi token lên collection chia sẻ. Khi token hết hạn lấy lại từ SDK. `firebaseUserId` là Firebase UID, không thay thế MongoDB user ID trong `assignee` (xem mục 28, 37).

Phần Email/Password dưới đây chỉ là phương án test development cũ, không phải chức năng auth của Planner và không cần bật khi kiểm thử bằng Google. Collection chuẩn Google-only bỏ qua request **Firebase - Sign in development user**, dùng token từ client; không thêm endpoint password/login/refresh riêng vào backend.

Trong Firebase development project:

1. Bật Email/Password sign-in provider.
2. Tạo một tài khoản chỉ dùng cho development.
3. Lấy Web API Key của đúng Firebase development project.
4. Điền local value cho `firebaseWebApiKey`, `devEmail`, `devPassword`.
5. Chạy request **Firebase - Sign in development user**.

Request sử dụng:

```http
POST https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={{firebaseWebApiKey}}
Content-Type: application/json
```

Body:

```json
{
  "email": "{{devEmail}}",
  "password": "{{devPassword}}",
  "returnSecureToken": true
}
```

Post-response script tự lưu token:

```javascript
pm.test('Firebase sign-in succeeds', () => {
  pm.response.to.have.status(200);
});

const body = pm.response.json();

pm.test('ID token exists', () => {
  pm.expect(body.idToken).to.be.a('string').and.not.empty;
});

pm.environment.set('firebaseIdToken', body.idToken);
pm.environment.set('firebaseRefreshToken', body.refreshToken);
pm.environment.set('firebaseUserId', body.localId);
```

Collection dùng Bearer Auth ở cấp collection:

```text
Authorization: Bearer {{firebaseIdToken}}
```

Health và Firebase sign-in override thành `No Auth`. Những request Planner được tạo sau này chọn `Inherit auth from parent`.

Firebase ID token có thời hạn. Khi protected endpoint trả `401` vì token hết hạn, chạy lại request sign-in trước khi kết luận backend có lỗi authentication.

### 23.6. Pre-request script và correlation ID

Collection đã có pre-request script chạy trước mỗi request:

```javascript
const correlationId = pm.variables.replaceIn('{{$guid}}');
pm.environment.set('correlationId', correlationId);
```

Mỗi Planner request thêm header:

```text
Accept: application/json
X-Correlation-Id: {{correlationId}}
```

Request có JSON body thêm:

```text
Content-Type: application/json
```

Không hardcode một correlation ID cố định cho cả collection run vì sẽ khó phân biệt request trong log.

### 23.7. Test script chuẩn cho một request

Mỗi request mới phải kiểm tra tối thiểu status, content type, correlation ID và contract chính:

```javascript
pm.test('status is 200', () => {
  pm.response.to.have.status(200);
});

pm.test('response is JSON', () => {
  const contentType = pm.response.headers.get('Content-Type');
  pm.expect(contentType).to.include('application/json');
});

pm.test('correlation ID is preserved', () => {
  const responseId = pm.response.headers.get('X-Correlation-Id');
  pm.expect(responseId).to.eql(pm.environment.get('correlationId'));
});

pm.test('response time is acceptable for local debugging', () => {
  const limit = Number(pm.environment.get('maxResponseTimeMs'));
  pm.expect(pm.response.responseTime).to.be.below(limit);
});
```

Ngưỡng response time trong Postman chỉ là cảnh báo phát triển, không phải load test hoặc performance SLA. Không đánh giá cache hoạt động chỉ vì request thứ hai nhanh hơn.

### 23.8. Lưu ID để nối nhiều request

Sau request create, lấy payload bất kể API đang dùng response trực tiếp hay `{ data }` envelope:

```javascript
const body = pm.response.json();
const payload = body.data ?? body;

pm.test('resource ID exists', () => {
  pm.expect(payload.id).to.be.a('string').and.not.empty;
});

pm.environment.set('workspaceId', payload.id);
```

Với task:

```javascript
const body = pm.response.json();
const payload = body.data ?? body;
pm.environment.set('taskId', payload.id);
```

Không copy ID thủ công giữa request nếu response đã có ID. Chaining bằng environment variable làm collection chạy lặp lại ổn định hơn.

### 23.9. Cấu trúc collection khi các module được triển khai

Mở rộng collection theo cấu trúc:

```text
Planner Backend
├── 00 - Health
├── 01 - Authentication
├── 02 - Workspaces
├── 03 - Workspace Members
├── 04 - Tasks
├── 05 - Reviews
├── 06 - GitHub Integration
├── 07 - Assets
└── 90 - Negative and Security
```

Contract route đề xuất; chỉ thêm vào collection sau khi endpoint tương ứng đã được code:

```text
POST   {{baseUrl}}/workspaces
GET    {{baseUrl}}/workspaces
GET    {{baseUrl}}/workspaces/{{workspaceId}}
POST   {{baseUrl}}/workspaces/{{workspaceId}}/tasks
GET    {{baseUrl}}/workspaces/{{workspaceId}}/tasks
GET    {{baseUrl}}/workspaces/{{workspaceId}}/tasks/{{taskId}}
POST   {{baseUrl}}/workspaces/{{workspaceId}}/tasks/{{taskId}}/start
POST   {{baseUrl}}/workspaces/{{workspaceId}}/tasks/{{taskId}}/reviews
```

Ví dụ create task:

```http
POST {{baseUrl}}/workspaces/{{workspaceId}}/tasks
Authorization: Bearer {{firebaseIdToken}}
Content-Type: application/json
X-Correlation-Id: {{correlationId}}
```

```json
{
  "title": "Implement task status workflow",
  "description": {
    "format": "disnote-document",
    "schemaVersion": 1,
    "id": "new-task-description",
    "blocks": [],
    "metadata": {
      "createdAt": "2026-12-01T00:00:00Z",
      "updatedAt": "2026-12-01T00:00:00Z"
    }
  },
  "assignee": ["{{plannerUserId}}"],
  "dueAt": "2027-01-01T00:00:00Z"
}
```

Test response:

```javascript
pm.test('task is created', () => {
  pm.response.to.have.status(201);
});

const body = pm.response.json();
const task = body.data ?? body;

pm.test('task has initial status', () => {
  pm.expect(task.status).to.eql('todo');
});

pm.environment.set('taskId', task.id);
```

Ví dụ chuyển trạng thái:

```http
POST {{baseUrl}}/workspaces/{{workspaceId}}/tasks/{{taskId}}/start
```

```json
{
  "expectedVersion": 1,
  "summary": "Starting implementation"
}
```

Không gửi `userId`, `role` hoặc actor ID từ client để backend tin dùng. Backend lấy actor từ Firebase token đã verify.

### 23.10. Kiểm tra State Pattern

Tạo folder flow chạy tuần tự:

```text
Create task -> todo
Start task -> in_progress
Submit review -> in_review
Approve -> done
Try done -> in_progress (must fail)
```

Request transition không hợp lệ phải trả error contract thống nhất, đề xuất HTTP `409 Conflict`:

```javascript
pm.test('invalid transition is rejected', () => {
  pm.response.to.have.status(409);
});

const body = pm.response.json();
pm.test('error code is stable', () => {
  pm.expect(body.code).to.eql('INVALID_TASK_TRANSITION');
});
```

Sau request thất bại, gọi lại `GET task` và xác nhận status không thay đổi.

### 23.11. Kiểm tra transaction bằng API

Postman kiểm tra được hành vi quan sát từ bên ngoài:

1. Chuyển status thành công.
2. GET task trả status mới.
3. GET task history có đúng một update tương ứng.
4. Gửi lại request gây conflict và xác nhận không tạo history thừa.

Không thêm endpoint debug để cố tình làm transaction thất bại trong production API. Trường hợp "save task thành công nhưng append history throw" phải được kiểm tra bằng integration test, nơi `TaskUpdateRepository` được cấu hình chủ động throw và sau đó query MongoDB để chứng minh cả hai write đã rollback.

### 23.12. Kiểm tra cache-aside bằng Postman

Flow kiểm tra:

1. Gọi `GET workspace board` lần đầu.
2. Gọi lại cùng request và xác nhận response contract giống nhau.
3. Chuyển status một task.
4. Gọi lại board.
5. Xác nhận board trả status mới, không phải cached status cũ.

Dùng backend log để quan sát cache hit/miss nếu đã bổ sung diagnostic log. Không dùng Postman response time làm bằng chứng duy nhất vì network, JIT, database pool và máy local đều tạo sai số.

Không tạo request Postman đọc trực tiếp Redis key. API test phải kiểm tra hành vi công khai; Redis implementation được kiểm tra riêng ở integration/observability layer.

### 23.13. Negative và security cases bắt buộc

| Case | Kết quả mong đợi |
|---|---|
| Không có `Authorization` | `401 Unauthorized` |
| Token sai hoặc hết hạn | `401 Unauthorized` |
| User không thuộc workspace | `404 Not Found` hoặc `403 Forbidden` theo contract đã chọn, phải nhất quán |
| Body thiếu field bắt buộc | `400 Bad Request` |
| Enum/status không hợp lệ | `400 Bad Request` |
| Transition không hợp lệ | `409 Conflict` |
| Resource không tồn tại | `404 Not Found` |
| Hai request update cùng version | một request thành công, request còn lại `409 Conflict` |
| Client gửi `role`, `actorId`, `ownerId` trái phép | bị bỏ qua hoặc reject; tuyệt đối không cấp quyền |
| Truy cập task của workspace khác | không trả dữ liệu task |

Test không có token bằng cách đặt request Auth thành `No Auth`, không xóa token khỏi environment vì sẽ ảnh hưởng các request sau.

Test token sai:

```text
Authorization: Bearer invalid-token
```

Không ghi token thật vào Example response hoặc export collection.

### 23.14. Chạy toàn bộ collection trong Postman

Trong Collection Runner:

1. Chọn collection **Planner Backend**.
2. Chọn environment **Planner - Local**.
3. Sắp xếp authentication trước các protected flow.
4. Chọn các folder đã được backend implement.
5. Chạy một iteration.
6. Sửa mọi failed assertion trước khi đổi API contract hoặc merge code.

Runner chạy request theo thứ tự và cho phép script truyền ID/token giữa các request. Không dựa vào dữ liệu còn sót từ lần chạy trước; flow create phải tự tạo resource cần dùng.

### 23.15. Chạy collection bằng Bash/Postman CLI

Cài CLI chính thức:

```bash
npm install --global postman-cli
postman --version
```

Chạy riêng health folder, không cần Firebase credential:

```bash
postman collection run \
  docs/backend/postman/Planner.postman_collection.json \
  --environment docs/backend/postman/Planner.local.postman_environment.json \
  -i "00 - Health" \
  --bail failure
```

Để chạy authentication/protected flow bằng local file, tạo bản private:

```bash
cp \
  docs/backend/postman/Planner.local.postman_environment.json \
  docs/backend/postman/Planner.local.private.postman_environment.json

code docs/backend/postman/Planner.local.private.postman_environment.json
```

Điền development credential vào file private rồi chạy:

```bash
postman collection run \
  docs/backend/postman/Planner.postman_collection.json \
  --environment docs/backend/postman/Planner.local.private.postman_environment.json \
  --bail failure
```

File `*.private.postman_environment.json` đã được yêu cầu ignore trong `.gitignore`. Chỉ dùng tài khoản Firebase development có quyền tối thiểu; không dùng tài khoản hoặc token production trên máy development/CI.

### 23.16. Quy tắc bảo trì collection

1. Endpoint code và Postman request phải thay đổi trong cùng pull request.
2. Không lưu secret thật trong collection/environment được commit.
3. Mọi protected request dùng collection-level Bearer Auth.
4. Mọi backend request gửi correlation ID.
5. Create request phải lưu ID cho request sau.
6. Mỗi endpoint có ít nhất một happy-path assertion và một negative case.
7. Không dùng status code `200` cho mọi tình huống; giữ đúng HTTP semantics.
8. Không thêm `setTimeout` hoặc delay cố định để che race condition.
9. Không dùng Postman thay cho transaction rollback integration test.
10. Khi response contract đổi, cập nhật Swagger/OpenAPI và Postman cùng lúc.

---

## 24. Nguồn tham khảo chính thức

- NestJS configuration và custom environment validation: https://docs.nestjs.com/techniques/configuration
- NestJS middleware: https://docs.nestjs.com/middleware
- NestJS interceptors: https://docs.nestjs.com/interceptors
- NestJS logger: https://docs.nestjs.com/application/logger
- NestJS caching: https://docs.nestjs.com/techniques/caching
- Postman environments: https://learning.postman.com/docs/use/send-requests/variables/managing-environments
- Postman pre-request scripts: https://learning.postman.com/docs/tests-and-scripts/write-scripts/pre-request-scripts
- Postman post-response tests: https://learning.postman.com/docs/tests-and-scripts/write-scripts/test-scripts/
- Postman Collection Runner: https://learning.postman.com/latest-v-12/docs/tests-and-scripts/running-collections/intro-to-collection-runs
- Postman CLI collection runs: https://learning.postman.com/docs/postman-cli/postman-cli-run-collection
- Firebase Auth REST API: https://firebase.google.com/docs/reference/rest/auth
- Mongoose transactions: https://mongoosejs.com/docs/transactions.html
- MongoDB transactions: https://www.mongodb.com/docs/manual/core/transactions/
- MongoDB transaction production considerations: https://www.mongodb.com/docs/manual/core/transactions-production-consideration/
- Firebase Admin SDK setup: https://firebase.google.com/docs/admin/setup
- Cloudflare R2 S3 API: https://developers.cloudflare.com/r2/get-started/s3/
- Cloudflare R2 với AWS SDK JavaScript v3: https://developers.cloudflare.com/r2/examples/aws/aws-sdk-js-v3/
- Octokit GitHub App: https://github.com/octokit/octokit.js

## 25. Tài liệu Planner được dùng làm nguồn

- `docs/database/requirement-snapshot.md`
- `docs/database/README.md`
- `docs/database/model.json`
- `docs/database/indexes.json`
- `docs/database/collection-validators.json`
- `docs/planner-erd-details.xlsx`

Tài liệu kiến trúc DisNote đính kèm chỉ được dùng làm chuẩn tham khảo về Modular Monolith, module boundaries, thin controller, config validation và quality gate. Planner cố ý không sao chép phần polyglot database, message queue, realtime và các domain không thuộc yêu cầu.

---

## 26. Phạm vi triển khai và nguồn contract

Các phần tiếp theo là đặc tả triển khai, không phải báo cáo hoàn thành. Không đánh dấu endpoint/feature đã có chỉ vì nó được liệt kê ở đây. Không tạo Postman request runnable cho endpoint chưa implement. Khi code khác contract phải sửa code hoặc ghi quyết định thay đổi kèm cập nhật schema, OpenAPI, Flutter và tests.

Nguồn nghiệp vụ: `../database/requirement-snapshot.md`, `README.md`, `data-dictionary.md`, `join-and-document-design.md`, `task-content-and-update-design.md`. Đường dẫn trong đoạn này tính từ thư mục chứa guide. Bản design là baseline; các giới hạn/policy API mới ở dưới được ghi rõ là quyết định của guide, chưa phải migration DB.

### 26.1. Schema sản phẩm giữ đúng 8 collection

| Module sở hữu | Collection | Bất biến cần giữ |
|---|---|---|
| users | users | firebaseUid unique; role admin/user; status active/suspended; workspace_owner là tập con workspace_member |
| workspaces | workspaces | taskPrefix unique, bất biến; nextTaskNumber tăng trong transaction; version dùng write guard; repositories embed |
| workspaces | workspace_invitations | tokenHash unique; một pending invitation/email/workspace; expiresAt luôn được kiểm trong command |
| topics | topics | thuộc một workspace; position Decimal128; creator là user ID |
| tasks | tasks | key unique; assignee nhiều người; description là object DisNoteDocument; version chống ghi đè |
| task-updates | task_updates | append-only; unique (taskId,taskVersion); currentUpdateId có ý nghĩa riêng |
| task-reviews | task_reviews | updateId thuộc taskId; review trỏ bản cập nhật/snapshot cố định |
| assets | assets | taskId là nguồn scope; objectKey unique; không lưu binary/signed URL |

Không thêm workspace_members, assignees, sessions, notifications, repositories hoặc audit collection cho baseline. Admin không mặc định được đọc mọi workspace. Không thêm priority, cancelled, custom status, avatar, chat, call, AI hoặc FCM khi chưa có yêu cầu và thiết kế dữ liệu tương ứng.

### 26.2. Quy ước triển khai module

Mỗi module có application/use-cases, application/ports nếu cần, domain/entities/policies/repositories, infrastructure/persistence/mongoose, presentation/controllers/dto và composition module. Relative imports `.js` theo ESM. Cross-module write đi qua application port và cùng TransactionContext; không query model nội bộ module khác từ controller.

Module hạ tầng chỉ dựng SDK. Use case phụ thuộc abstraction, không inject Octokit/Firebase/Redis/R2 trực tiếp. Dùng Clock port để kiểm thử hạn và deadline. ID BSON dùng ObjectId; UUID chỉ phù hợp correlation ID/nonce/idempotency key. Ví dụ generator dùng UUID/name là skeleton phải thay trước khi code nghiệp vụ; không dùng làm schema Mongo sản phẩm.

# PHẦN II — FOUNDATION VÀ HTTP CONTRACT

## 27. Quy ước API, validation và concurrency

### 27.1. Response/error chung

Tất cả route nghiệp vụ ở `/api/v1`; các bảng dưới ghi đường dẫn sau prefix. Resource trả object trực tiếp; collection trả `{items,nextCursor}`; `204` không có body. Health giữ response riêng mục 13; không bọc thêm envelope vào health hoặc response đã gửi trực tiếp.

```json
{
  "statusCode": 409,
  "code": "TASK_VERSION_CONFLICT",
  "message": "Task has changed. Reload before retrying.",
  "correlationId": "request-id",
  "details": { "expectedVersion": 3 }
}
```

Global exception filter map domain error sang HTTP, không trả stack, database query, token hay raw input. `details` chỉ chứa thông tin đã whitelist; không echo giá trị credential validation. Error codes là hằng số public của API; message có thể đổi/ngôn ngữ hóa, client dùng code.

| HTTP | Code tiêu biểu | Ý nghĩa |
|---|---|---|
| 400 | VALIDATION_FAILED, INVALID_CURSOR | DTO/ID/query sai |
| 401 | AUTH_REQUIRED, INVALID_ID_TOKEN | Thiếu hoặc sai Firebase token |
| 403 | USER_SUSPENDED, GOOGLE_SIGN_IN_REQUIRED, FORBIDDEN | User bị khóa, sai provider hoặc thiếu quyền trong resource đã được phép nhìn thấy |
| 404 | RESOURCE_NOT_FOUND | Không tồn tại hoặc actor ngoài workspace; cùng contract chống dò tenant |
| 409 | TASK_VERSION_CONFLICT, INVALID_TASK_TRANSITION, STALE_SUBMISSION, OWNER_TRANSFER_REQUIRED | Conflict dữ liệu/nghiệp vụ |
| 413 | PAYLOAD_TOO_LARGE | Request/document vượt giới hạn |
| 422 | DOCUMENT_SCHEMA_UNSUPPORTED, INVALID_EVIDENCE | Nội dung đúng kiểu JSON nhưng sai contract nghiệp vụ |
| 429 | RATE_LIMITED | Quá hạn mức; trả Retry-After |
| 503 | DEPENDENCY_UNAVAILABLE | Không thể xác minh dependency bắt buộc; không giả thành công |

ValidationPipe bật transform, whitelist, forbidNonWhitelisted; ObjectId pipe chỉ nhận 24 hex; các body expectedVersion là int >=0. Parse ngày ISO có timezone thành UTC; ngày không hợp lệ phải bị từ chối. Không nhận raw Mongo filter/operator/sort từ client. Query booleans parse rõ `'true'`/`'false'`, không dùng Boolean('false').

### 27.2. Pagination, filter và limits đề xuất

Cursor keyset chứa khóa sort và _id; encode base64url là cách truyền, không phải chữ ký bảo mật. Validate shape, sort, filter fingerprint; query luôn thêm workspace scope từ authorization, kể cả cursor do client sửa. Với sort thời gian: `(createdAt,_id)`; với thứ tự: `(position,_id)`. Chỉ hỗ trợ allowlist sort có index, không trả toàn bộ lịch sử/board không giới hạn.

Giới hạn khởi điểm của guide: page mặc định 20/max 100, title 1–200 ký tự, displayName 1–100, summary/comment 1–4000, request JSON tối đa 1 MiB, document tối đa 512 KiB/2000 blocks/depth 32, evidence tối đa 20, assignee tối đa 50, repositories tối đa 50/workspace. Đây là policy mới cần encode thành constants + DTO + document boundary và kiểm thử; không coi là khả năng hiệu năng đã đo. Vượt BSON 16 MiB phải được chặn sớm, không chờ database lỗi. Thêm hạn mức membership/task/asset theo cấu hình vận hành khi đo được nhu cầu.

### 27.3. Transaction command chuẩn

1. Verify identity và DTO; kiểm sơ bộ dữ liệu dependency ngoài Mongo với timeout.
2. Trong transaction: đọc actor active, acquire write guard trên workspace bằng cập nhật version, recheck membership/owner; các command membership/assignment/task/review cùng dùng guard này.
3. Đọc task theo _id + workspaceId; kiểm expectedVersion, lifecycle và references thuộc scope.
4. Ghi compare-and-set task với expectedVersion, tăng version đúng một lần; append một task_updates cùng taskVersion, tạo task_reviews nếu là review.
5. Commit rồi invalidate cache; lỗi Redis sau commit không rollback hoặc trả rằng Mongo chưa ghi. Nếu commit outcome chưa xác định, trả lỗi retryable và hướng dẫn refetch; không blind replay command.

Callback transaction có thể chạy lại: không gửi email, tạo URL, gọi GitHub, mutate shared array hoặc tạo side effect ngoài Mongo bên trong. Tạo command IDs ổn định trước callback. Dùng retry của driver theo error label và timeout hữu hạn; không retry mọi lỗi 409. Giữ transaction ngắn, await tuần tự khi dùng cùng session. Write guard serialize theo workspace là baseline cho team nhỏ, cần đo contention trước khi thay đổi.

Idempotency Redis chỉ là tối ưu chống double click, không bảo đảm exactly-once khi Redis mất dữ liệu. Với task create, client có thể gửi `clientRequestId` ObjectId làm `_id` ứng viên; server kiểm tra uniqueness và payload/actor/workspace tương ứng qua created event, duplicate trả resource cũ chỉ khi trùng ý định, khác payload trả 409. Nếu cần idempotency bền vững cho command khác phải có thiết kế lưu receipt và cập nhật schema được review; không tự thêm collection rồi tuyên bố giữ baseline 8 collection.

# PHẦN III — AUTHENTICATION VÀ USERS

## 28. Google-only auth và hồ sơ

### 28.1. Auth boundary

ThrottlerGuard → FirebaseAuthGuard → resolve Planner user → use case policy. FirebaseAuthGuard verify đúng project/expiry/signature; Google-only yêu cầu claim `firebase.sign_in_provider === 'google.com'`, email tồn tại và `email_verified === true`. Không tin client khai provider/email/role. Route bootstrap user cho phép identity hợp lệ chưa có Mongo profile; các route khác cần profile active.

Hai ID khác nhau: Firebase UID là chuỗi identity; `users._id` là Mongo ObjectId dùng creator/assignee/reviewer. Response `/users/me` trả `id` cho Flutter; `firebaseUid` không thay được các FK. Upsert bằng firebaseUid unique, duplicate-key race phải đọc lại. Chỉ tạo mới với role=user, status=active và hai mảng membership rỗng; không reset role/status/membership của user cũ khi login.

| Method/route | Input | Kết quả/policy |
|---|---|---|
| POST /auth/bootstrap | Không nhận identity trong body | 200 user hiện tại hoặc mới tạo; Google identity verified; suspended trả 403 |
| GET /users/me | — | 200 profile riêng, id Mongo và memberships hợp lệ |
| PATCH /users/me | displayName | Chỉ sửa tên; không mass-assign role/status/email/membership |
| POST /auth/revoke-sessions | Token Google mới, auth_time trong 5 phút | Thu hồi refresh tokens Firebase của chính user; 204 khi thành công |

displayName local không bị ghi đè mỗi lần đăng nhập. Email sync chỉ lấy từ verified identity; không tự gộp hai UID bằng email. Invite dùng email normalize trim/lowercase, không bỏ dấu chấm hoặc phần `+tag` Gmail vì đó là policy khác. Thông tin profile member khác chỉ gồm id/displayName và email nếu thật sự cần trong UI team; không lộ mảng membership của workspace khác.

Logout thường là Firebase SDK signOut phía client (và google_sign_in signOut nếu có phiên plugin); không cần xóa Mongo user. SignOut không vô hiệu hóa tức thì ID token đã copy. Chính sách revoke-sessions chỉ có hiệu lực tức thì với API khi guard dùng checkRevoked=true; baseline chọn kiểm tra này cho route nghiệp vụ, xử lý lỗi mạng Firebase thành 503, không thành invalid token. Refresh là trách nhiệm Firebase SDK; backend không phát JWT hoặc nhận refresh token của client.

Không có đổi/reset mật khẩu, đăng ký email/password hoặc token login tự tạo. Chưa có requirement xóa tài khoản: không expose DELETE /users/me cho đến khi định nghĩa xử lý owner, lịch sử và Firebase–Mongo compensation.

Nghiệm thu: login đồng thời chỉ tạo một user; token sai project/provider/email chưa verify bị từ chối; user suspended bị chặn dù token còn hạn; sửa tên không đổi quyền; revoked token bị từ chối theo policy đã cấu hình.

# PHẦN IV — WORKSPACES VÀ MEMBERSHIP

## 29. Workspace, mã tham gia và lời mời

### 29.1. Permission matrix của baseline

| Thao tác | Active member | Owner | System admin không có membership |
|---|---|---|---|
| Xem workspace/team/topics/tasks/history | Có | Có | Không |
| Tạo/sửa task, assign, move, tạo/sửa topic | Có | Có | Không |
| Start/progress/submit | Chỉ assignee active | Chỉ khi cũng là assignee | Không |
| Comment review | Có, kể cả assignee | Có | Không |
| Approve/request changes | Không thuộc snapshot.assignee của submission | Cùng quy tắc, không bypass self-review | Không |
| Reopen done hoặc hủy submission để sửa | Không | Có, lý do bắt buộc | Không |
| Sửa workspace, invite, code, remove, transfer, repo | Không | Có | Không |
| Leave | Có | Chỉ sau transfer | Không áp dụng |

Đây là policy API được chốt trong guide để triển khai; nếu muốn giới hạn sửa task theo creator thì phải thay matrix/test trước. Creator không đồng nghĩa owner/assignee. Quyền reviewer xét snapshot assignee, không dùng danh sách assignee hiện tại để lách self-review.

### 29.2. API workspace

| Method/route | Body/query chính | Kết quả |
|---|---|---|
| POST /workspaces | name, taskPrefix | 201 workspace; tạo workspace + add owner/member trong transaction |
| GET /workspaces | cursor, limit | Chỉ workspace trong users.workspace_member |
| GET /workspaces/:workspaceId | — | 200; member không nhận joinCode |
| PATCH /workspaces/:workspaceId | name, expectedVersion | Owner; không cho đổi taskPrefix/nextTaskNumber |
| GET /workspaces/:workspaceId/members | cursor, limit, q | Team projection có giới hạn |
| POST /workspaces/join | code | 200; active verified user; idempotent bằng addToSet |
| GET /workspaces/:workspaceId/join-code | — | Owner xem mã/hạn hiện tại |
| POST /workspaces/:workspaceId/join-code/rotate | expiresAt?, expectedVersion | Owner; mã CSPRNG mới; retry duplicate key có giới hạn |
| DELETE /workspaces/:workspaceId/join-code | expectedVersion qua query | Owner; unset mã và hạn, không kick member cũ |
| POST /workspaces/:workspaceId/leave | — | 204; owner trả OWNER_TRANSFER_REQUIRED |
| DELETE /workspaces/:workspaceId/members/:userId | — | Owner remove; không tự remove owner |
| POST /workspaces/:workspaceId/ownership-transfer | newOwnerId, expectedVersion | Owner mới là member active; owner cũ vẫn là member |

Một owner/workspace: users.workspace_owner là nguồn duy nhất. Không lưu ownerId ở workspaces. taskPrefix chuẩn hóa uppercase và pattern `[A-Z][A-Z0-9]{1,9}` là policy mới; unique toàn hệ thống, không tái sử dụng để đổi mã task cũ. nextTaskNumber là SỐ TIẾP THEO sẽ cấp: khởi tạo 1; findOneAndUpdate tăng 1 và lấy document trước update để cấp số cũ. Seed có PLN-1..5 thì nextTaskNumber=6, task tiếp theo nhận số 6 rồi counter thành 7.

Remove/leave phải cùng transaction với pull membership và gỡ user khỏi task.assignee. Mỗi task đổi assignment tăng version + log assigned; thao tác nhiều task phải có giới hạn bảo đảm transaction hoàn tất, quá ngưỡng từ chối trước ghi và yêu cầu quy trình maintenance được thiết kế riêng, không chia batch để lại membership/assignment nửa chừng. Từ chối remove/leave khi user là assignee của task in_review cho đến khi owner reopen các task liên quan. Giữ creator/mentions/history; không rewrite snapshot. Không có hard-delete workspace/task/topic trong baseline để tránh xóa lịch sử chưa có policy retention.

### 29.3. Invitation không phụ thuộc email delivery

| Method/route | Hành vi |
|---|---|
| POST /workspaces/:workspaceId/invitations | Owner nhập email, thời hạn; 201, trả invitationId và token/link một lần |
| GET /workspaces/:workspaceId/invitations | Owner list trạng thái, không trả tokenHash |
| DELETE /workspaces/:workspaceId/invitations/:invitationId | Owner revoke pending; replay revoke trả 204 |
| POST /workspace-invitations/accept | Body token; identity Google email verified khớp lời mời |

Token random >=32 bytes bằng crypto, chỉ lưu SHA-256 hash; hạn khởi điểm 7 ngày/max 30. Token không đi log/query string; link chia sẻ dùng URL fragment, frontend POST token. Không cần SMTP để owner copy link gửi ngoài ứng dụng; không quảng cáo đã gửi email. Nếu thêm auto-send phải thiết kế provider, retry và receipt riêng.

Trong transaction lock workspace, recheck owner/user/invitation. Nếu pending cũ đã hết hạn thì chuyển expired trước khi tạo lại để không mắc partial unique index. Accept phải CAS status=pending + expiresAt>now rồi addToSet membership. Replay accepted chỉ trả thành công cho user có email khớp và vẫn là member; không tái nhập bằng invite cũ sau khi bị remove. TTL database không thay kiểm tra hạn và không xóa invite audit theo mặc định.

Nghiệm thu: join đua rotate/revoke; hai transfer đồng thời; remove đua assign/progress; email mismatch/expired/revoked; concurrent accept; owner không leave trực tiếp; ngoài tenant không đọc được team hay mã join.

# PHẦN V — GITHUB INTEGRATION

## 30. Kết nối repository và PR evidence

| Method/route | Quyền/hành vi |
|---|---|
| POST /workspaces/:workspaceId/github/installation-link | Owner; trả GitHub App install URL với state random một lần |
| GET /github/setup | Google-authenticated API callback do Flutter gọi, nhận installationId + state |
| GET /workspaces/:workspaceId/github/repositories/available | Owner; liệt kê repo App thực sự truy cập được |
| POST /workspaces/:workspaceId/github/repositories | Owner; githubId + installationId; server lấy fullName từ GitHub |
| GET /workspaces/:workspaceId/github/repositories | Member; danh sách đã gắn, không token |
| DELETE /workspaces/:workspaceId/github/repositories/:githubId | Owner; unlink có expectedVersion, giữ lịch sử PR cũ |
| POST /webhooks/github | Public với Firebase guard nhưng bắt buộc chữ ký webhook |

GitHub Setup URL nên trỏ trang Flutter callback. Trang đó hoàn tất Google auth nếu cần rồi gọi GET /github/setup với Bearer; trình duyệt redirect từ GitHub không tự mang Firebase Authorization header. State lưu Redis theo actor+workspace+TTL 10 phút, consume atomic, mất Redis thì bắt đầu lại. Không nhận arbitrary redirect URL; dùng allowlist frontend origin.

Không chấp nhận installationId chỉ vì client gửi hoặc app token đọc được installation. Sau setup phải có bằng chứng installation thuộc flow được owner ủy quyền (đối chiếu event installation.created đã verify với tài khoản cài và owner flow; hoặc GitHub user authorization chứng minh quyền admin installation). State một mình không chứng minh ownership của một installation tùy ý. Khi chưa có bằng chứng thì không link, không mở endpoint tin client. Nếu chọn GitHub user OAuth cho việc chứng minh, đó là authorization integration riêng, không đổi Google-only login, cần bổ sung client credentials/flow và schema/state thích hợp trước khi implement.

Mảng repositories lưu `{githubId,fullName,installationId}` với ID dạng string để không mất độ chính xác. Check quyền ngoài transaction; khi ghi recheck workspace version, owner và uniqueness githubId. Không overwrite cả mảng từ payload client. Uninstall/suspend/repository removed làm liên kết không sử dụng được; xác minh hiện trạng GitHub khi cần thay vì tin webhook cache.

PR: parse host `github.com`, owner/repo/pull/positive-number; xác minh repo ID trong workspace và URL khớp dữ liệu API; installation còn truy cập được. Nhánh image/link không gọi GitHub. PR merged không tự done; owner/reviewer quyết định review. Lỗi GitHub/rate-limit không coi PR hợp lệ; trả 503 và retry-after khi có.

Webhook dùng rawBody bytes, HMAC-SHA256 với GITHUB_WEBHOOK_SECRET, check prefix/length rồi timingSafeEqual; không stringify JSON để tính lại. Allowlist event/action, giới hạn body; dedupe X-GitHub-Delivery sau khi xác minh. Chỉ ack sau xử lý thành công hoặc ghi receipt bền vững đã thiết kế; không ack rồi xử lý bằng promise không được await. Không có receipt collection/queue trong baseline nên handler ngắn, idempotent và có job reconciliation GitHub định kỳ để bù mất delivery/Redis. Không hứa exactly-once hoặc thứ tự delivery.

Nghiệm thu: sai signature/raw body; replay delivery; repo ngoài installation; state của actor khác/hết hạn; metadata rename; uninstall; arbitrary installation ID; API GitHub unavailable; PR của repo đã unlink không được dùng cho submission mới.

# PHẦN VI — TOPICS VÀ TASKS

## 31. Tạo, sửa, giao, tra cứu và kéo thả

### 31.1. Routes và DTO

| Method/route | Input chính | Hành vi |
|---|---|---|
| POST /workspaces/:workspaceId/topics | title | 201 topic, position do server cấp |
| GET /workspaces/:workspaceId/topics | cursor, limit | Scope workspace, sort position/_id |
| PATCH /workspaces/:workspaceId/topics/:topicId | title, expectedWorkspaceVersion | Serialize bằng workspace version vì topic chưa có version |
| POST /workspaces/:workspaceId/topics/:topicId/move | beforeId?, afterId?, expectedWorkspaceVersion | Chỉ reorder trong workspace |
| POST /workspaces/:workspaceId/tasks | title, description, dueAt, assignee[], topicId?, clientRequestId? | 201, todo/0%, creator từ actor; created event |
| GET /workspaces/:workspaceId/tasks | filter, sort, cursor, limit | Cùng query contract cho List/Kanban |
| GET /workspaces/:workspaceId/tasks/:taskId | — | Task detail, version, can* capability projection |
| GET /workspaces/:workspaceId/tasks/by-key/:key | — | Tra chính xác PLN-123 trong workspace |
| PATCH /workspaces/:workspaceId/tasks/:taskId | title?, description?, dueAt?, expectedVersion | edited event, không nhận status/progress/actor |
| PUT /workspaces/:workspaceId/tasks/:taskId/assignees | assignee[], expectedVersion | Thay tập assignee, active cùng workspace; assigned event |
| POST /workspaces/:workspaceId/tasks/:taskId/move | topicId?, standalone?, beforeId?, afterId?, expectedVersion | moved event; không di chuyển qua workspace |
| GET /workspaces/:workspaceId/board | topicId?, status?, cursor?, limit | Trang có giới hạn, không trả toàn bộ tasks vô hạn |

PATCH không cho object rỗng, null không thay omitted. Move dùng `standalone:true` để unset topicId; không gửi topicId cùng standalone. Neighbor phải nằm cùng nhóm đích, không được là task đang move, before/after phải có thứ tự hợp lệ; server tính Decimal128 ở giữa, không tin position do client. Không dùng JS float để round-trip Decimal128. Hết khoảng biểu diễn thì rebalance transaction, tăng version và log moved cho task bị đổi; giới hạn quy mô giống batch membership.

Task create trong transaction lock workspace + increment nextTaskNumber, dùng giá trị counter trước increment làm số được cấp; insert task với version=1 + created event taskVersion=1. Tránh dùng snapshot mới nhất như lịch sử thay cho task_updates. task.key chỉ server cấp, không tái dùng số đã commit; transaction abort có thể rollback increment. taskPrefix/number không lấy từ client.

### 31.2. Rich document và mentions

`description` giữ nguyên DisNoteDocument JSON object, không HTML/Markdown/string JSON. Tích hợp actual core validator đúng phiên bản tương thích Flutter; chỉ @IsObject không đủ. Chặn schemaVersion tương lai bằng DOCUMENT_SCHEMA_UNSUPPORTED; không strip props/plugin blocks hợp lệ. Validate kích thước/depth trước traversal, không recursion vô hạn. Document metadata dates vẫn là ISO string; task dates là BSON Date.

Duyệt block/content theo registry contract để trích mention entityId, dedupe thành tasks.mentions ObjectId[]; mention mới phải là active workspace member. Không nhận mentions[] độc lập mâu thuẫn JSON. Refs asset phải thuộc task, đã upload và hợp lệ. URL trong document chỉ cho scheme an toàn; FE render có escaping, không execute HTML/script từ document. Label mention không được dùng làm identity. User rời workspace không xóa mention lịch sử; profile projection hiển thị đã rời mà không lộ quyền nơi khác.

Do asset bắt buộc taskId, tạo task với document chưa có ảnh trước, rồi upload ảnh và PATCH description. Không tạo asset mồ côi trước khi có task hoặc gắn taskId giả.

### 31.3. Query và deadline

Allowlist filters: q (title hoặc key), topicId/standalone, status[], creator, assignee[] (any/all khai báo rõ), mentionsUserId, progress min/max, createdFrom/To, updatedFrom/To, dueFrom/To, overdue. Khoảng thời gian `[from,to)` và UTC. Validate min<=max; giới hạn số giá trị `$in`. Không triển khai filter tùy ý trên description JSON hoặc regex client gửi.

`overdue = dueAt < serverNow && status in [todo,in_progress]`. In_progress 100% vẫn overdue; in_review không overdue dù chưa done. Trả serverNow/overdue derived khi cần, không lưu flag cron dễ lỗi thời. List/Kanban là cách hiển thị client, không tạo view_preferences collection. Thống kê theo status/progress/deadline áp dụng cùng tenant/filter; task in_review không bị tính là done.

Indexes baseline trong `../database/indexes.json`; với tổ hợp filter/sort chưa được index, đo explain/executionStats ở dataset đại diện, thêm index có lý do. q title dùng text index nếu phù hợp ngôn ngữ, q key ưu tiên exact lookup; không cam kết substring full-text nếu chưa bổ sung engine/index. API không có hard delete task trong baseline.

Nghiệm thu: multi-assignee; standalone; duplicate key race; topic/asset/mention ngoài tenant; concurrent edit 409; move cùng vị trí/khác topic; cursor stable theo sort khi không có mutation; deadline boundary UTC; document round-trip không mất block/props.

# PHẦN VII — PROGRESS VÀ HISTORY

## 32. Command cập nhật task và lịch sử bất biến

| Method/route | Input | Điều kiện/kết quả |
|---|---|---|
| POST /workspaces/:workspaceId/tasks/:taskId/start | expectedVersion, summary | Assignee; todo → in_progress, progress=0; started event |
| POST /workspaces/:workspaceId/tasks/:taskId/updates | expectedVersion, summary, progress, evidence? | Assignee; in_progress; progress int 0..100; progress event |
| GET /workspaces/:workspaceId/tasks/:taskId/updates | cursor, limit | Timeline sort taskVersion; member |
| GET /workspaces/:workspaceId/tasks/:taskId/updates/:updateId | — | update.taskId phải khớp taskId |

Timeline append-only không có PATCH/DELETE. update_type chỉ một trong created/started/progress/submission/review_commented/approved/changes_requested/edited/moved/assigned/reopened. Dùng `task_updater` cho actor, không đổi thành creator của update. summary bắt buộc; event tự động assigned/moved/edited có summary server sinh từ thay đổi thực.

Mỗi command thực sự thay đổi task hoặc comment review tăng tasks.version một lần và ghi một task_updates cùng taskVersion trong transaction. No-op có thể trả resource hiện tại với version giữ nguyên; client không giả định mọi request đều tạo event. changes lưu before/after đúng phần thay đổi, IDs và changes.reviewId; không chứa secrets/token/signed URL.

currentUpdateId chỉ trỏ lần progress/submission gần nhất (không phải event mới nhất); khi create/start có thể omitted. Review/edited/moved/assigned không tùy tiện đổi pointer này. Sau changes_requested, pointer có thể còn trỏ submission cũ nhưng status không in_review; kiểm tra stale không chỉ nhìn pointer. Query child phải kiểm task cha + membership trước, dù child không có workspaceId.

Lỗi append history phải rollback task và counter/version. Hai update cùng expectedVersion chỉ một commit; CAS matchedCount=0 map 409 chứ không tự ghi đè. Lịch sử giữ nguyên khi user rời hoặc task được giao lại. Không công bố audit toàn hệ thống từ task_updates vì nó chỉ bao phủ task.

# PHẦN VIII — SUBMISSION VÀ REVIEW

## 33. Review theo snapshot, không approve dữ liệu đã thay đổi

| Method/route | Input | Điều kiện |
|---|---|---|
| POST /workspaces/:workspaceId/tasks/:taskId/submissions | expectedVersion, summary, evidence[] | Assignee active; in_progress; evidence không rỗng |
| POST /workspaces/:workspaceId/tasks/:taskId/reviews | expectedVersion, updateId, verdict, comment, progress? | verdict comment/approved/changes_requested; quy tắc dưới |
| GET /workspaces/:workspaceId/tasks/:taskId/reviews | updateId?, cursor, limit | Member; khớp task/update |
| POST /workspaces/:workspaceId/tasks/:taskId/reopen | expectedVersion, summary, progress | Owner; done hoặc in_review → in_progress; progress 0..99 |

Submission: validate evidence + refs, deep-clone snapshot `{title,description,assignee,mentions}`, lưu evidence trên update, status=in_review/progress=100, currentUpdateId=submissionId trong một transaction. Snapshot không thêm attachments[]. Dependency verification ngoài transaction rồi recheck repo/asset references trong transaction; timeout hoặc dependency không xác minh được thì không nộp.

Comment: member active có thể nhận xét update cụ thể, không đổi status/progress; tạo task_reviews + review_commented event, tăng taskVersion để giữ cùng mô hình lịch sử. Không biến comment thành approval.

Approve/request changes: task đang in_review; updateId=currentUpdateId; update_type=submission; actor không thuộc snapshot.assignee, vẫn là active member. expectedVersion phải khớp task hiện tại, không so với taskVersion của submission vì comment có thể tăng version. Một reviewer hợp lệ approve là đủ; transaction ghi review + approved event và done/100%. Hai reviewer đua quyết định chỉ một thắng.

Changes requested bắt buộc comment và progress 0..99; chuyển in_progress, ghi task_reviews + changes_requested event, cần nộp lại trước lần approve sau. Không sửa quyết định review cũ. Nội dung/assignee/evidence bị khóa khi in_review; owner phải reopen trước khi sửa. Khi done, các command edit/assign/progress bị chặn cho đến owner reopen; move vị trí chỉ là tổ chức và được phép, vẫn ghi event/version. Mọi transition cần summary hoặc comment rõ; không PATCH status để bypass workflow.

Nghiệm thu: submission không evidence; tự approve; user bị remove trước review; review update khác task; approve snapshot cũ sau reopen/resubmit; concurrent reviewers; deep snapshot không đổi khi description hiện tại sửa; PR merge không tự done; lịch sử ghi đúng reviewId/taskVersion.

# PHẦN IX — ASSETS VÀ R2

## 34. Upload, download và vòng đời ảnh

### 34.1. API và quy trình không thêm collection

| Method/route | Chức năng |
|---|---|
| POST /workspaces/:workspaceId/tasks/:taskId/assets/upload-intents | Member được sửa task; fileName,mimeType,byteSize → assetId, PUT URL, uploadToken, expiresAt |
| POST /workspaces/:workspaceId/tasks/:taskId/assets/complete | uploadToken → HEAD/kiểm nội dung, tạo assets metadata, trả assetId |
| POST /workspaces/:workspaceId/tasks/:taskId/assets/:assetId/download-url | Member; scope task+asset; GET URL ngắn hạn |
| GET /workspaces/:workspaceId/tasks/:taskId/assets | Danh sách metadata được finalize, pagination |
| DELETE /workspaces/:workspaceId/tasks/:taskId/assets/:assetId | Chỉ asset không còn referenced ở task/history/snapshot/evidence; mặc định từ chối khi chưa chứng minh an toàn |

Upload intent lưu Redis TTL, chưa insert assets vì schema hiện không có pending/status. Server cấp objectKey ngẫu nhiên chứa taskId/assetId, không dùng fileName làm đường dẫn. uploadToken opaque, bind actor/task/key/MIME/size, không log. Redis mất intent hoặc URL hết hạn thì tạo intent mới; object orphan được sweep sau grace period. Complete phải nhận đúng actor, recheck task editability; duplicate complete trả asset đã finalize chỉ khi matching.

Policy ảnh khởi điểm: JPEG/PNG/WebP, tối đa 10 MiB; không nhận SVG/HTML thực thi. Presigned ContentType không chứng minh MIME nội dung hoặc size; HEAD kiểm size/headers và đọc giới hạn bytes để kiểm file signature. Chặn decompression bomb bằng giới hạn pixel khi decode. Không lưu metadata active nếu vượt limit; cleanup object bị từ chối. Nếu cần file tùy ý/antivirus phải bổ sung quarantine/scan lifecycle, không gọi flow ảnh hiện tại là upload an toàn mọi định dạng.

Presigned PUT còn hạn có thể overwrite object đã kiểm: complete copy object bằng adapter sang final objectKey mới không có PUT URL public, kiểm lại final object trước insert metadata; cleanup staging sau đó. Với lỗi giữa R2 và Mongo, dùng compensation + orphan sweep, không mở Mongo transaction chờ R2. Metadata chỉ insert sau kiểm tra; khi transaction thất bại có thể còn final orphan, sweep theo objectKey + grace period. Lock complete theo intent và CAS/unique objectKey, không dựa vào Redis để bảo đảm duy nhất vĩnh viễn.

### 34.2. Quyền và cleanup

Bucket private; không trả access key/secret/public listing. R2 CORS cho đúng origins frontend, PUT/GET/HEAD và headers cần dùng; CORS không phải authorization. Presigned URL là bearer capability, đã cấp thì có thể dùng đến hết hạn dù membership vừa đổi; TTL ngắn và không ghi log URL. Nếu cần thu hồi ngay phải dùng download proxy/flow khác.

Không garbage collect asset chỉ vì description hiện tại bỏ block: scan cả mọi snapshot và evidence được giữ. Retention hiện chưa có purge lịch sử nên asset từng được tham chiếu lịch sử không được xóa. Sweep staging/unreferenced chỉ sau grace period lớn hơn TTL upload + thời gian complete tối đa, kiểm reference lần cuối; chạy dry-run trước, không sweep bucket không thuộc Planner prefix. Job lặp an toàn, có lock và số lượng giới hạn, fail không mất metadata hợp lệ.

Nghiệm thu: MIME giả, vượt size, complete chưa upload, token hết hạn/khác actor, asset khác task, overwrite staging, Mongo insert fail sau R2, retry complete, browser CORS, denied download sau remove, snapshot vẫn tải được ảnh còn hợp lệ.

# PHẦN X — SECURITY, CACHE, ADMIN VÀ QUALITY

## 35. Bảo mật và kiểm chứng sản phẩm

### 35.1. Authorization và operational security

Mặc định deny qua APP_GUARD; @Public chỉ liveness/readiness được lọc thông tin và GitHub webhook có signature riêng. Swagger production tắt hoặc giới hạn truy cập. Readiness không trả host/URI/exception details. Membership phải đọc từ Mongo cho quyết định quyền; không cache authorization lâu hoặc tin capability flags từ FE.

Rate-limit theo trusted IP ở lớp trước auth và actor ở command đã xác thực; join/invite/installation/upload/revoke có bucket chặt hơn. Nếu nhiều instance phải dùng Redis throttler storage adapter đã được kiểm thử, không giả định @nestjs/throttler tự chia sẻ counter chỉ vì đã tạo Redis provider. Trust proxy chỉ cho proxy biết trước; không tin X-Forwarded-For tùy ý. Redis cho cache có thể fail-open; rate-limit endpoint nhạy cảm/nonce fail-closed khi mất Redis, nêu rõ 503.

Không fetch arbitrary evidence link ở backend: chỉ validate HTTPS URL, không follow redirect để tránh SSRF; PR chỉ gọi GitHub SDK tới host cố định. Validate tenant cho mọi asset/topic/update/review/invite ref, không chỉ resource route. Không trả joinCode/tokenHash/objectKey/private metadata trong serializer thông thường.

CORS API allowlist chính xác Web origins; mobile không phụ thuộc CORS. Bearer flow không dùng cookie session; nếu sau này dùng cookie phải bổ sung CSRF/SameSite. Chỉ HTTPS ngoài localhost, headers Helmet, body/timeouts/request limits; redaction bao gồm Authorization/cookie/token/private key/joinCode/invite token/uploadToken/signed URL. Mặc định production tắt body diagnostics, log actorId/resourceId/code/correlationId sau khi đã sanitize; không log document nội dung mặc định.

### 35.2. Redis cache không làm sai quyền hoặc deadline

Key namespace `planner:<environment>:` và version schema cache. Cache domain data có TTL, lỗi cache quay về Mongo khi an toàn. Authorize trước đọc cache; key chứa scope workspace + normalized query/cursor/projection, không trộn owner/member view. Không cache signed URL vào board/task JSON dùng chung.

Mutation commit rồi invalidate. Delete cache đơn thuần có race reader cũ set lại: dùng generation per workspace lấy từ authoritative workspace.version; reader chỉ set entry mang generation đã đọc, request mới kiểm generation hiện tại từ Mongo. Nếu triển khai Redis-only generation phải mô tả cửa sổ stale sau lỗi Redis/restart, có TTL ngắn và test; không hứa strong consistency. Tính overdue theo serverNow tại response, không cache boolean quá hạn. Task detail viết xong trả trực tiếp committed state; history/review không dùng cached state để quyết định quyền.

### 35.3. System admin có giới hạn

Role admin/user đã có trong schema; không tạo API client tự promote. Provision admin qua maintenance script có dry-run, điều kiện target firebaseUid chính xác và audit vận hành. Baseline admin chỉ quản lý trạng thái user:

| Method/route | Policy |
|---|---|
| GET /admin/users | Admin active, cursor/filter status; projection tối thiểu |
| PATCH /admin/users/:userId/status | active/suspended + reason; không sửa memberships/role |

Từ chối tự suspend hoặc suspend admin cuối cùng; nếu target đang là owner, yêu cầu transfer trước để tránh workspace mất quản trị. Các admin mutation dùng cùng lock trên document admin điều phối được chọn từ user admin đã provision, recheck actor/target trong transaction để ngăn race; nếu chưa implement serialization thì không mở endpoint status. Suspend block ở API ngay theo Mongo status, có thể revoke Firebase sessions sau commit với retry/reconciliation; không tuyên bố transaction xuyên Firebase+Mongo. Lý do admin ghi structured security log được đưa tới log sink có retention; schema users hiện không có reason field nên không tự chèn vào document. Không tuyên bố có audit DB bất biến cho admin nếu chưa bổ sung thiết kế riêng.

### 35.4. Ma trận kiểm thử có bằng chứng

| Nhóm | Bằng chứng bắt buộc |
|---|---|
| Domain | State transition, progress bounds, self-review, snapshot semantics bằng unit tests |
| Environment | Thiếu secret, invalid number/boolean, không log giá trị; subprocess khởi động fail trước listen |
| Mongo standalone | Counter, ownership, assignment cleanup, CAS, bù trừ và khôi phục lịch sử trên MongoMemoryServer |
| Concurrency | Promise đồng thời cùng version, remove-vs-assign, rotate-vs-join, hai approve; kiểm DB sau test |
| Auth/tenant | Không token, token sai project/provider, revoked, suspended, cross-tenant mọi child route |
| Firebase/GitHub/R2 | Adapter unit tests + integration thật tách riêng, ghi rõ mock vs live |
| Document | Actual library validator, round-trip sample, version tương lai, limits/refs/mention sai |
| HTTP/OpenAPI | Happy/negative cho route đã triển khai; header/error/pagination/DTO contract |
| Resilience | Redis down, GitHub rate-limited, Firebase unavailable, R2 complete lỗi, shutdown giữa ghi |
| Performance | Dataset và workload đại diện, p50/p95/p99/error rate, explain index, memory; ngưỡng theo mục tiêu đã chốt |

Không thay test rollback bằng Postman. Không coi build pass là nghiệp vụ pass. Ghi report gồm commit/hash source nếu có, runtime, command, môi trường, dataset, test passed/failed/skipped và artifact log đã redact. Không đánh dấu live integration đã đạt từ mock hoặc từ validation offline. Kiểm thử DB dùng namespace/test database riêng, cleanup chỉ prefix/test run của chính nó, không xóa production.

Chạy từ backend: `npm run lint`, `npm run build`, rồi các unit/integration/e2e scripts thực sự có trong package.json. Không chạy lệnh test chưa khai báo rồi ghi là pass. Với thay đổi chỉ tài liệu, kiểm tra references/contract và ghi rõ không có runtime test cho chức năng được mô tả.

# PHẦN XI — DEPLOYMENT VÀ VẬN HÀNH KHÔNG DOCKER

## 36. Build, secrets, migration và recovery

### 36.1. Env flow cần hiểu trước khi deploy

ConfigModule.forRoot đọc `.env` + process.env (process env ưu tiên), gọi validateEnvironment(raw) để transform số/boolean và validate trước khi dựng provider. Defaults chỉ cho setting an toàn, credentials không default. ConfigService đọc giá trị đã validate; generic `<number>` không tự convert. `ENV.PORT` là tên key, không phải port. Không destructure process.env trong application/domain. ESM relative imports có `.js`; Node runtime 22 theo baseline, package-lock commit và npm ci để tái lập.

Config bổ sung nếu triển khai feature tương ứng phải đồng bộ ENV, EnvironmentVariables, .env.example, provider và tests: frontend callback origin/URL GitHub, Redis prefix, HTTP body limits, max asset size, upload intent TTL, cache TTL và timeout/retry limits. Không tự tạo tên env trong service mà chưa có contract. App policy constants có thể giữ trong source nếu không cần operator thay đổi.

### 36.2. Quy trình release

1. Build trên checkout sạch theo lockfile: npm ci → lint → tests phù hợp → npm run build. Không scaffold lại project hoặc nâng major ngoài kế hoạch.
2. Tạo artifact gồm dist/, package.json, package-lock.json; cài production dependencies bằng npm ci --omit=dev trên host tương thích. Không copy .env/secrets/logs/node_modules từ máy dev.
3. Trên VPS chạy Node.js process trực tiếp với systemd/PM2 hoặc process manager có restart/backoff. Không yêu cầu Docker/Compose hoặc tạo image. Coolify chỉ dùng khi môi trường triển khai đáp ứng được yêu cầu không Docker; nếu không thì chạy process trực tiếp trên VPS.
4. Mount credential ở đường dẫn runtime, cấp quyền chỉ user dịch vụ đọc; environment được process manager inject. Không dùng Windows path trên Linux. Development/prod có DB, Redis namespace và Firebase project riêng; dùng DB user ít quyền.
5. Chạy migration/index script explicit trước khi chuyển traffic; autoIndex=false production. So sánh indexes/validators hiện có trước apply; không syncIndexes/dropIndex tự động gây mất index. DDL ngoài business transaction.
6. Start process cổng nội bộ, reverse proxy TLS, CORS Web origins; liveness process riêng readiness Mongo/Redis. Firebase/R2/GitHub kiểm tra qua smoke test hoặc dependency status có timeout, không gọi mọi SDK liên tục trên liveness.
7. Smoke Google sign-in → bootstrap → workspace → task → upload → submit → reviewer khác approve; kiểm quyền outsider và secrets redaction, sau đó mới mở traffic.

Gọi enableShutdownHooks, ngừng nhận request rồi drain với timeout, đóng Mongo/Redis; không kill ngay transaction đang chạy. Production không chạy start:dev hoặc phụ thuộc pino-pretty dev-only. Mọi lệnh đổi dữ liệu production phải có scope, backup và dry-run khi phù hợp; không dùng URI thật trong tài liệu/report.

### 36.3. Backup, rollback và công việc định kỳ

Backup Mongo nhất quán theo topology có transaction, kiểm thử restore vào DB tách biệt; backup R2 objects cùng chính sách retention metadata/history. Redis không phải backup business data. Đặt RPO/RTO theo nhu cầu vận hành và đo bằng restore drill; chưa có kết quả thì ghi chưa đo, không tự cam kết thời gian.

Release migration theo expand/contract, code cũ đọc được schema trong rollback window; destructive migration cần kế hoạch riêng. Nếu backup restore Mongo mà R2 đã xóa objects thì snapshot sẽ hỏng, do đó asset retention phải dài hơn recovery window.

Jobs khởi điểm: mark invitation expired; sweep upload staging/orphan có grace; reconcile GitHub installation access; retry revoke sessions chưa hoàn tất từ danh sách vận hành. Timer trong process không phải queue bền vững: multi-instance phải có lease/fencing hoặc scheduler ngoài; mỗi job idempotent, bounded và catch-up query DB. Không hứa durable email/push/job receipt khi schema chưa có nơi lưu. Theo dõi readiness, HTTP error/latency, transaction conflicts, dependency errors, object orphan count và cache hit/miss; alert theo baseline đo thực tế.

# PHẦN XII — FLUTTER CONTRACT VÀ TIẾN ĐỘ TRIỂN KHAI

## 37. Tích hợp Web/Android không nhầm identity và workflow

Flutter dùng cùng Firebase project của backend từng môi trường, Google-only; lấy Firebase ID token từ SDK trước API, không hardcode token hoặc private key. Khi 401, SDK refresh token và retry tối đa một lần nếu an toàn; không tự retry POST non-idempotent. 403 suspended/forbidden cần UX riêng; 409 refetch resource và cho user quyết định, không tự ghi đè thay đổi người khác.

Backend serialize ObjectId thành string, Date thành ISO UTC, Decimal128 position thành string nếu public; không trả BSON Extended JSON. firebaseUid không dùng làm assignee. `/auth/bootstrap` hoặc `/users/me` trả `id` Mongo; Postman dùng plannerUserId/assigneeUserId tương ứng. Các field internal như tokenHash/credentials không có trong response DTO.

Luồng task có ảnh: tạo task → upload intent → PUT trực tiếp R2 → complete → PATCH description với assetId + expectedVersion → start/update → submit evidence → reviewer khác approve/request changes. Gọi API lấy URL ảnh khi render, không persist URL. Khi task in_review, UI disable edit và mô tả thao tác reopen; backend vẫn enforce dù UI bị bypass.

OpenAPI mô tả bearer scheme `firebase`, enum status/verdict/update_type, discriminated evidence union, canonical document envelope và JSON examples hợp lệ. OperationId ổn định; schemas có examples/required/error codes; export spec từ build đã implement, kiểm diff với Flutter DTO. Route thiết kế trong guide không tự xuất thành API đang có. Capability fields canEdit/canSubmit/canReview chỉ giúp UX, luôn kiểm lại server.

Web: Firebase authorized domains, API CORS và R2 CORS là ba cấu hình riêng. Android: đúng applicationId, debug/release/Play signing fingerprints; không sửa package name sau khi đăng ký mà quên Firebase app. Không bật Email/Password chỉ để có token test production. Dùng hai Google accounts development để kiểm self-review/membership.

## 38. Ma trận đầy đủ yêu cầu và checklist bàn giao

### 38.1. Coverage theo requirement-snapshot

| Dòng yêu cầu gốc | Chức năng | Contract trong guide | Bằng chứng phải có trước khi đánh dấu xong |
|---|---|---|---|
| 3–5 | Google đăng ký/đăng nhập, logout; không đổi mật khẩu | 10, 28, 37 | Google Web+Android, token verification, logout/revoke semantics |
| 6 | Chỉnh sửa tên profile | 28 | PATCH tên không đổi identity/role |
| 7–10 | Tạo/sửa/xem workspace, mời tham gia | 29 | Membership/owner/invitation transaction và tenant tests |
| 11 | Workspace nhiều repo | 30 | Install authorization, connect/unlink, repo access tests |
| 12 | Topic task | 31 | CRUD được hỗ trợ và reorder trong scope |
| 13–14 | Task standalone/topic, title/description/link/ảnh | 31, 34 | Document round-trip, upload+download thật |
| 15 | Mention user | 31.2 | Trích từ JSON, active member, không giả identity |
| 16 | Status task | 32–33 | 4 states, policy transition, không cancelled |
| 17–18 | Lịch sử cập nhật summary và % | 32 | Task/event atomic rollback và CAS race |
| 19 | Giao một/nhiều người | 29, 31 | Array FK active members, assignment history |
| 20 | Review từng update và submission | 33 | Comment không đổi status, approval snapshot, self-review |
| 21 | Gắn PR | 30, 33 | Repository permission + URL/number verified |
| 22–23 | Task key, search title/key | 31 | Counter/unique key concurrent, scope search |
| 24 | Filter thuộc tính task | 31.3 | Allowlist query, index/explain, pagination |
| 25 | Ảnh description, xem chi tiết | 31.2, 34, 37 | Asset resolver, quyền download, signed URL TTL |
| 26 | Kéo thả giữa topic | 31.1 | Neighbors/Decimal128/CAS/rebalance |
| 27 | Kanban/List | 31.3, 37 | Cùng dataset/filter, view client local |
| 28 | Todo 0%, in_review 100% chưa done | 32–33 | Transition và review tests |
| 29 | Lý do chuyển trạng thái, minh chứng | 32–33 | Summary bắt buộc, submission evidence union |
| 30 | createdAt/deadline/overdue | 31.3 | UTC boundary, overdue không đồng nghĩa progress<100 |

Các endpoint admin/revoke-sessions và limits là bổ sung vận hành của guide, không phải requirement gốc. Xóa tài khoản/workspace/task, archive, notification/email/push, AI/chat/call và GitHub user OAuth chưa là feature baseline; cần quyết định riêng trước khi mở rộng scope.

### 38.2. Trình tự triển khai và gate

| Bước | Deliverable | Gate trước bước kế |
|---|---|---|
| A | Env/providers/auth/error contract | Fail-fast, lint/build, health, Google token thật |
| B | Users/workspaces/invitations/ownership | Transaction membership, tenant/concurrency tests |
| C | Topics/tasks/document boundary/query | Schema/index, multi-assignee, key allocation, validation |
| D | Progress/history | CAS, rollback, append-only, pointer semantics |
| E | Assets/submission/reviews | Snapshot/self-review, R2 live flow, cleanup failure paths |
| F | GitHub connections/PR/webhooks | Install proof, signature, dependency failures, replay |
| G | Security/cache/admin và Flutter contract | Permission matrix, cache race, Google Web+Android flows |
| H | Deployment/restore/performance | Smoke, backup restore proof, observability, measured targets |

Không đợi xong UI mới viết test nghiệp vụ. Mỗi feature bàn giao gồm code theo layer, DTO/OpenAPI, indexes/validator nếu đổi schema, tests thật, Postman endpoint đã implement, report rõ môi trường/bằng chứng và cập nhật trạng thái.

Checklist release:

- [ ] Tất cả dòng requirements ở 38.1 có endpoint/use case và case kiểm thử tương ứng; mục chưa làm ghi pending rõ.
- [ ] Không còn skeleton/name/UUID giả ở domain Mongo sản phẩm; generator template được chỉnh theo ESM và FK ObjectId trước khi dùng.
- [ ] Không có secret/token/URI thật trong source, spec, Postman hoặc logs.
- [ ] Không có đường cấp quyền bằng role/userId/body từ client hoặc skip auth vì cache.
- [ ] Tạo/sửa/move/assign/update/submit/review/reopen giữ đúng transaction/version/history.
- [ ] Google Web/Android và hai tài khoản reviewer đã chạy end-to-end; build không thay bằng chứng auth.
- [ ] Đã chạy lint/build và unit/integration/E2E phù hợp; failures/skipped không bị tính là pass.
- [ ] Backup/restore, deploy/rollback, job recovery và timeout/dependency behavior đã có runbook/bằng chứng.

### 38.3. Tài liệu chính thức đối chiếu phần bổ sung

- NestJS config và validation: https://docs.nestjs.com/techniques/configuration
- NestJS authorization: https://docs.nestjs.com/security/authorization
- Firebase verify ID tokens: https://firebase.google.com/docs/auth/admin/verify-id-tokens
- Firebase quản lý phiên: https://firebase.google.com/docs/auth/admin/manage-sessions
- MongoDB transaction production considerations: https://www.mongodb.com/docs/manual/core/transactions-production-consideration/
- GitHub chữ ký webhook: https://docs.github.com/en/webhooks/using-webhooks/validating-webhook-deliveries
- GitHub delivery/retry practices: https://docs.github.com/en/webhooks/using-webhooks/best-practices-for-using-webhooks
- R2 presigned URL: https://developers.cloudflare.com/r2/api/s3/presigned-urls/
- R2 browser CORS: https://developers.cloudflare.com/r2/buckets/cors/

