# Planner Backend

Deploy toàn bộ Web + API trên Coolify: xem [hướng dẫn Compose](../deploy/README.md).
Docker image chạy Node 22.19.0, tạo collections/indexes trước khi khởi động;
`TRUST_PROXY_HOPS` mặc định `0`, đặt `2` cho chuỗi Coolify → Nginx → NestJS.

Backend API cho **Planner** — công cụ quản lý task đơn giản dành cho team nhỏ, xây dựng theo kiến trúc **Modular Monolith** bằng **NestJS 11** và **TypeScript strict**.

---

## 1. System Design

### Kiến trúc tổng quan

Toàn bộ backend chạy trong một process NestJS duy nhất theo mô hình **Modular Monolith**, kết nối tới các service hạ tầng triển khai độc lập:

```text
Flutter Web / Android
        │
        │ HTTPS REST (/api/v1) + Authorization: Bearer <Firebase ID Token>
        ▼
NestJS API (Planner Backend)
        ├── Global Guards        ──> ThrottlerGuard -> FirebaseAuthGuard (@Public() opt-out)
        ├── Global Pipes/Interc. ──> ValidationPipe (strict) + Logging / ClassSerializer
        ├── Infrastructure       ──> MongoDB (Mongoose), Redis (ioredis),
        │                            Firebase Admin, Cloudflare R2 (S3), GitHub App (Octokit)
        └── Domain Modules       ──> health, auth, users, workspaces, topics,
                                     tasks, task-updates, task-reviews, assets, github-integrations
```

### Stack & Quy ước cốt lõi

| Thành phần | Công nghệ / Lựa chọn | Vai trò |
|---|---|---|
| Runtime & Framework | Node.js `22.19.0` (Pure ESM), NestJS 11, TypeScript (`nodenext`) | REST API `/api/v1`, DI container |
| Database chính | MongoDB + Mongoose 8 | Lưu user, workspace, topic, task, history, review, asset metadata |
| Cache & Rate Limit | Redis (`ioredis`) | Cache-aside, rate limiting (`@nestjs/throttler`) |
| Authentication | Firebase Admin (`firebase-admin/auth`) | Verify Firebase ID Token từ Flutter; không tự phát hành JWT riêng |
| Object Storage | Cloudflare R2 (`@aws-sdk/client-s3`) | Lưu ảnh/file qua presigned URL; MongoDB chỉ giữ metadata |
| GitHub Integration | GitHub App (`octokit`) | Kết nối repository & xác minh Pull Request evidence |
| Logging & API Docs | Pino (`nestjs-pino`), Swagger/OpenAPI | Structured log (redact secrets), Swagger tại `/api/docs` |

### Dependency Direction & Patterns

Mỗi module nghiệp vụ tuân theo Clean/Layered Architecture:

```text
presentation ──> application ──> domain
infrastructure ────────────────> domain / application ports
```

- **Domain** không import NestJS, Mongoose, Octokit, Redis hoặc HTTP DTO.
- **Controller** chỉ nhận HTTP input, lấy user từ `@CurrentUser()`, gọi Use Case và trả response.
- **Patterns áp dụng**: State Pattern (chuyển trạng thái task hợp lệ), Repository Pattern, Adapter/Port Pattern (cô lập SDK ngoài), Strategy Pattern (xác minh evidence), Cache-aside (Redis), Unit of Work (MongoDB standalone, ghi theo version và bù trừ khi lỗi).
- **Default-Deny Auth**: `FirebaseAuthGuard` dùng `APP_GUARD` toàn cục; mọi route mặc định yêu cầu Firebase ID Token, chỉ route công khai mới gắn `@Public()`.

---

## 2. Structure Folder

```text
planner-backend/
├── scripts/
│   ├── setup-structure.cjs                 # Tạo khung cấu trúc Phần I
│   ├── generate-module.cjs                 # Wrapper gọi generate-module.sh
│   └── generate-module.sh                  # Generator khung module nghiệp vụ (kebab-case)
├── secrets/                                # Chứa credential local (Git ignore, chỉ giữ .gitkeep)
├── src/
│   ├── common/
│   │   ├── application/
│   │   │   └── unit-of-work.ts             # Contract Unit of Work
│   │   ├── auth/
│   │   │   ├── authenticated-user.type.ts  # Type AuthenticatedUserType & AuthenticatedUserRequest
│   │   │   ├── current-user.decorator.ts   # @CurrentUser() parameter decorator
│   │   │   ├── firebase-auth.guard.ts      # Global guard verify Firebase ID token
│   │   │   └── public.decorator.ts         # @Public() metadata decorator
│   │   ├── cache/                          # Cache-aside ports, Redis adapter & keys
│   │   ├── constants/
│   │   │   ├── app.constants.ts            # Hằng số app (port, prefix, swagger path...)
│   │   │   ├── environment.constants.ts    # Keys chuẩn cho ConfigService (ENV.*)
│   │   │   └── injection-tokens.constants.ts # Symbol tokens cho DI
│   │   ├── domain/
│   │   │   └── transaction-context.ts      # Ngữ cảnh bù trừ thao tác ghi
│   │   └── http/
│   │       ├── request-id.util.ts          # Sinh/validate X-Correlation-Id
│   │       └── request-response-logging.interceptor.ts
│   ├── config/
│   │   └── environment.validation.ts       # Validate & ép kiểu biến môi trường khi startup
│   ├── infrastructure/
│   │   ├── database/                       # DatabaseModule (Mongoose) & MongoUnitOfWorkService
│   │   ├── firebase/                       # FirebaseModule (FIREBASE_APP, FIREBASE_AUTH)
│   │   ├── github/                         # GithubModule (Octokit App)
│   │   ├── redis/                          # RedisModule & RedisLifecycleService
│   │   └── storage/                        # StorageModule (Cloudflare R2 S3Client)
│   ├── modules/
│   │   ├── health/                         # Liveness & readiness endpoints
│   │   ├── tasks/                          # Module nghiệp vụ tasks (skeleton + domain/infra)
│   │   └── github-integrations/            # Ports & Octokit adapter cho GitHub
│   ├── app.module.ts
│   └── main.ts
├── .dockerignore
├── .editorconfig
├── .env.example                            # Template biến môi trường công khai
├── .gitignore
├── .node-version                           # 22.19.0
├── .nvmrc                                  # 22.19.0
├── nest-cli.json
├── package.json
└── tsconfig.json
```

> **Trạng thái hiện tại**: Đã hoàn thiện cấu hình root, `environment.validation.ts`, `DatabaseModule`, `RedisModule`, `FirebaseModule` và bộ `src/common/auth/` (đến hết Phần 10 của guide). Các file thuộc Phần 11–15 (`StorageModule`, `GithubModule`, `HealthModule`, `AppModule`, `main.ts`) và Mục 22 đang để sẵn khung skeleton (`export {};`) để triển khai tiếp.

---

## 3. Các biến môi trường (`.env`) tối thiểu cần thiết

Backend sử dụng `validateEnvironment` (`class-transformer` + `class-validator`) chạy ngay khi khởi động — **thiếu hoặc sai định dạng bất kỳ biến bắt buộc nào, app sẽ dừng ngay lập tức**.

Sao chép mẫu từ `.env.example`:

```bash
cp .env.example .env
```

### Danh sách biến bắt buộc phải có giá trị hợp lệ để app boot

| Nhóm | Biến | Yêu cầu validate |
|---|---|---|
| App / CORS | `CORS_ORIGINS` | Chuỗi không rỗng (phân tách bởi dấu phẩy, ví dụ `http://localhost:3001`) |
| MongoDB | `MONGODB_URI` | Khớp `/^mongodb(?:\+srv)?:\/\//` |
| Redis | `REDIS_URL` | Khớp `/^rediss?:\/\//` |
| Firebase Admin | `FIREBASE_PROJECT_ID` | Chuỗi không rỗng, khớp đúng Firebase project |
| Firebase Admin | `GOOGLE_APPLICATION_CREDENTIALS` | Đường dẫn tới JSON service account (ví dụ `./secrets/firebase-service-account.json`) |
| Cloudflare R2 | `R2_ACCOUNT_ID` | Chuỗi không rỗng |
| Cloudflare R2 | `R2_ACCESS_KEY_ID` | Chuỗi không rỗng |
| Cloudflare R2 | `R2_SECRET_ACCESS_KEY` | Chuỗi không rỗng |
| Cloudflare R2 | `R2_BUCKET` | Chuỗi tối thiểu 3 ký tự |
| GitHub App | `GITHUB_APP_ID` | Số nguyên dương (`@IsInt()`, `@IsPositive()`) |
| GitHub App | `GITHUB_PRIVATE_KEY_PATH` | Đường dẫn tới file `.pem` (ví dụ `./secrets/github-app.private-key.pem`) |
| GitHub App | `GITHUB_WEBHOOK_SECRET` | Chuỗi tối thiểu 32 ký tự |

### Các biến có sẵn giá trị mặc định (có thể giữ nguyên ở local)

| Biến | Mặc định | Ghi chú |
|---|---|---|
| `NODE_ENV` | `development` | `development` \| `test` \| `production` |
| `APP_NAME` | `planner-backend` | Chuỗi không rỗng |
| `PORT` | `3000` | `1` – `65535` |
| `API_PREFIX` | `api/v1` | Global API prefix |
| `SWAGGER_ENABLED` | `true` | Chỉ nhận boolean hoặc `'true'` / `'false'` |
| `LOG_LEVEL` | `info` | `fatal` \| `error` \| `warn` \| `info` \| `debug` \| `trace` |
| `HTTP_DIAGNOSTICS_ENABLED` | `true` | Boolean |
| `HTTP_LOG_BODY` | `true` | Nên đặt `false` ở production |
| `HTTP_LOG_BODY_MAX_CHARS` | `4000` | `500` – `20000` |
| `THROTTLE_TTL_MS` | `60000` | Số nguyên dương (ms) |
| `THROTTLE_LIMIT` | `120` | Số nguyên dương |
| `R2_PRESIGNED_URL_TTL_SECONDS` | `900` | `60` – `3600` (giây) |

> **Bảo mật**: Tuyệt đối không commit `.env` hoặc các file key trong `secrets/` (`firebase-service-account.json`, `github-app.private-key.pem`) lên Git.

---

## 4. Quy tắc chạy dự án

### Yêu cầu trước khi chạy

- **Node.js**: `22.19.0` (khớp `.nvmrc` và `.node-version`), chạy **ESM** (`"type": "module"`, `"module": "nodenext"`).
- **Quy ước import ESM**: Mọi relative import trong file `.ts` bắt buộc thêm đuôi `.js` (ví dụ `import { AppModule } from './app.module.js'`); package CommonJS như `ioredis` dùng named import (`import { Redis } from 'ioredis'`).
- **npm**: `10.x` trở lên
- Đảm bảo đứng tại thư mục `planner-backend/` khi chạy lệnh (vì các đường dẫn `./secrets/...` tính theo working directory hiện tại).
- MongoDB và Redis là service độc lập (deploy/chạy riêng bên ngoài, không cài vào project).

### Các lệnh thường dùng

```bash
# 1. Cài dependencies theo lockfile
npm ci

# 2. Chạy development (watch mode)
npm run start:dev

# 3. Kiểm tra code & build (bắt buộc pass trước khi commit)
npm run lint
npm run build

# 4. Chạy test (khi đã có file *.spec.ts)
npm test

# 5. Build và chạy production
npm run build
npm run start:prod

# 6. Tạo module nghiệp vụ mới theo kiến trúc chuẩn (tên bắt buộc kebab-case)
npm run generate:module -- <module-name>
# Ví dụ xem trước: npm run generate:module -- workspaces --dry-run
```

> Lưu ý: `npm run format` chạy `prettier --write "src/**/*.ts" "test/**/*.ts"`. Khi `test/` chưa có file `*.ts`, có thể format riêng `npx prettier --write "src/**/*.ts"` hoặc dùng `npm run lint`.

---

## 5. Quy tắc Commit

### Format commit message (Conventional Commits)

```text
<type>(<scope>): <mô tả ngắn gọn bằng tiếng Anh hoặc tiếng Việt rõ ràng>
```

**Các `type` chuẩn:**
- `feat`: Thêm tính năng hoặc module mới (`feat(auth): add global firebase auth guard`)
- `fix`: Sửa lỗi (`fix(config): fix parseBoolean string check`)
- `refactor`: Tái cấu trúc code không đổi hành vi (`refactor(tasks): extract status transition rule`)
- `docs`: Cập nhật tài liệu (`docs(readme): document setup, env, and system design`)
- `chore`: Cấu hình, dependencies, tooling (`chore(deps): configure redis and mongodb modules`)
- `test`: Thêm hoặc sửa unit/integration/e2e test (`test(auth): add firebase guard unit tests`)

### Checklist bắt buộc trước mỗi commit / push

1. **Không lọt secret**: Kiểm tra `git status` để chắc chắn `.env`, `.env.*` (trừ `.env.example`), `secrets/*` (trừ `secrets/.gitkeep`), key `.pem`/`.json` không bị staged.
2. **Pass kiểm tra chất lượng**:
   - `npm run lint` đạt `0` errors.
   - `npm run build` thành công.
   - Chạy `npm test` nếu có test liên quan.
3. **Commit gọn theo phạm vi**: Mỗi commit chỉ giải quyết một việc rõ ràng; không gộp nhiều thay đổi không liên quan hoặc đẩy file build `dist/` lên repo.
