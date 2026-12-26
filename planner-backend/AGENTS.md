# AGENTS.md — Planner Backend Engineering Guide

Tài liệu tham chiếu nhanh dành cho AI coding agents làm việc trong `planner-backend`.
Tài liệu thiết kế chi tiết nằm ở `../docs/backend/PLANNER_BACKEND_SUPER_GUIDE.md` (nếu mở từ root workspace `Planner/`).

---

## 1. System Design & Architecture Rules

- **Kiến trúc**: **Modular Monolith** trên **NestJS 11 + TypeScript ESM** (`"type": "module"`, `"module": "nodenext"`, `strictNullChecks`, `noImplicitAny`, cấm dùng `any` để né type).
- **Quy ước import ESM**:
  - Mọi relative import trong file `.ts` bắt buộc có đuôi `.js` (ví dụ `import { ENV } from '../../common/constants/environment.constants.js'`).
  - Các package Pure ESM như `octokit` import trực tiếp ở đầu file (`import { App } from 'octokit'`).
  - Các package CommonJS như `ioredis` dùng named import (`import { Redis } from 'ioredis'`).
  - Script chạy Node CommonJS dùng đuôi `.cjs` (`scripts/*.cjs`).
- **Dependency direction bắt buộc** cho các module nghiệp vụ:
  ```text
  presentation -> application -> domain
  infrastructure -----------> domain / application ports
  ```
- **Ranh giới layer**:
  - `domain`: TypeScript thuần — **không** import NestJS, Mongoose, Octokit, Redis, Firebase hay HTTP DTO.
  - `application`: Use cases, ports/interfaces, strategies — phụ thuộc abstraction (`@Inject(TOKEN)` + interface), **không** inject SDK ngoài trực tiếp.
  - `infrastructure`: Mongoose repositories, Redis cache-aside adapter, Octokit/Firebase/R2 wrappers.
  - `presentation`: Controllers & DTOs — controller chỉ nhận HTTP input, lấy user qua `@CurrentUser()`, gọi use case và trả response; không chứa business logic.
- **Auth model (Default-Deny + `@Public()`)**:
  - `FirebaseAuthGuard` dùng làm `APP_GUARD` toàn cục sau `ThrottlerGuard`.
  - Mọi route mặc định yêu cầu `Authorization: Bearer <Firebase ID Token>`.
  - Chỉ route công khai (như `/health/*`, webhooks) mới gắn `@Public()`.
  - Không tin `userId`, `role` hay `workspaceId` từ client gửi trong body để cấp quyền; luôn lấy identity từ `request.user` (`@CurrentUser()`) và kiểm tra membership từ MongoDB.
- **Provider & Infrastructure**:
  - SDK bên ngoài (`FIREBASE_APP`, `FIREBASE_AUTH`, `REDIS`, `R2_CLIENT`, `GITHUB_APP`) chỉ khởi tạo tập trung trong `src/infrastructure/*` thông qua `INJECTION_TOKENS` (`Symbol`).
  - Không gọi `process.env.*` rải rác; mọi env key đi qua `ENV.*` (`environment.constants.ts`) và `ConfigService`.
  - Không viết `static getInstance()` (dùng singleton mặc định của NestJS DI).
  - Không gọi Redis, GitHub, Firebase hoặc R2 bên trong callback MongoDB transaction.

---

## 2. Folder Structure

- `scripts/`: `setup-structure.cjs`, `generate-module.cjs`, `generate-module.sh` (tạo module nghiệp vụ chuẩn theo tên `kebab-case`).
- `secrets/`: Chỉ chứa credential local (được Git ignore, chỉ track `secrets/.gitkeep`).
- `src/common/auth/`: `authenticated-user.type.ts`, `public.decorator.ts`, `current-user.decorator.ts`, `firebase-auth.guard.ts`.
- `src/common/cache/`: `cache-keys.ts`, `application-cache.port.ts`, `redis-cache-aside.adapter.ts`, `application-cache.module.ts`.
- `src/common/constants/`: `app.constants.ts`, `environment.constants.ts`, `injection-tokens.constants.ts`.
- `src/common/domain/` & `src/common/application/`: `transaction-context.ts`, `unit-of-work.ts`.
- `src/common/http/`: `request-id.util.ts`, `request-response-logging.interceptor.ts`.
- `src/config/`: `environment.validation.ts`.
- `src/infrastructure/`: `database/`, `redis/`, `firebase/`, `storage/`, `github/`.
- `src/modules/`: `health/`, `tasks/`, `github-integrations/`, và các module domain tiếp theo.

> Lưu ý: Các file chứa `// Structure only: implement this file following PLANNER_BACKEND_SUPER_GUIDE.md.\nexport {};` là skeleton chờ triển khai theo các phần tiếp theo của guide.

---

## 3. Minimum Environment Variables (`.env`)

`validateEnvironment` chạy đồng bộ lúc bootstrap và **fail-fast** nếu thiếu hoặc sai format:

- **Bắt buộc không có default**:
  - `CORS_ORIGINS` (non-empty string)
  - `MONGODB_URI` (`mongodb://` hoặc `mongodb+srv://`)
  - `REDIS_URL` (`redis://` hoặc `rediss://`)
  - `FIREBASE_PROJECT_ID`, `GOOGLE_APPLICATION_CREDENTIALS`
  - `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET` (min length 3)
  - `GITHUB_APP_ID` (positive int), `GITHUB_PRIVATE_KEY_PATH`, `GITHUB_WEBHOOK_SECRET` (min length 32)
- **Có default trong `EnvironmentVariables`**:
  - `NODE_ENV=development`, `APP_NAME=planner-backend`, `PORT=3000`, `API_PREFIX=api/v1`, `SWAGGER_ENABLED=true`, `LOG_LEVEL=info`, `HTTP_DIAGNOSTICS_ENABLED=true`, `HTTP_LOG_BODY=true`, `HTTP_LOG_BODY_MAX_CHARS=4000`, `THROTTLE_TTL_MS=60000`, `THROTTLE_LIMIT=120`, `R2_PRESIGNED_URL_TTL_SECONDS=900`.
- `enableImplicitConversion` bị **tắt** toàn cục; boolean dùng `parseBoolean` (chỉ nhận boolean thật hoặc `'true'`/`'false'`), số dùng `@Type(() => Number)`.

---

## 4. Run & Verification Rules

- Luôn chạy lệnh từ thư mục `planner-backend/` (Node.js `22.19.0`, xem `.nvmrc` / `.node-version`).
- Chạy dev: `npm run start:dev`
- Kiểm tra chất lượng sau mỗi thay đổi:
  - `npm run lint` (phải đạt `0` errors)
  - `npm run build` (`nest build` phải pass)
  - `npm test` (khi module có test)
- Tạo module nghiệp vụ mới: `npm run generate:module -- <kebab-case-name>` (không tạo test scaffold rỗng).

---

## 5. Commit Rules & Safety

- Dùng **Conventional Commits**: `<type>(<scope>): <summary>` (`feat`, `fix`, `refactor`, `docs`, `chore`, `test`).
- **Tuyệt đối không** sửa `package-lock.json` bằng tay, không chạy `npm install --force` / `--legacy-peer-deps`.
- **Tuyệt đối không** đọc/in/commit nội dung `.env` hoặc file trong `secrets/` (`firebase-service-account.json`, `github-app.private-key.pem`).
- Luôn kiểm tra `git status` và pass `npm run lint && npm run build` trước khi commit hoặc push.
