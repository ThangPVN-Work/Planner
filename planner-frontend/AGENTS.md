# AGENTS.md — Planner Frontend Engineering Guide

Tài liệu tham chiếu nhanh dành cho AI coding agents và lập trình viên làm việc trong `planner-frontend/`.
Tài liệu kiến trúc và hướng dẫn chi tiết nằm ở:
- `../docs/frontend/PLANNER_FLUTTER_WEB_ARCHITECTURE.md`
- `../docs/frontend/PLANNER_FLUTTER_SUPER_GUIDE.md`
- `./docs/` (`architecture.md`, `api_contract.md`, `auth_and_environments.md`, `document_and_assets.md`, `testing_and_release.md`)

---

## 1. SDK, Ngôn ngữ & Quy ước Kỹ thuật Bắt buộc

- **Toolchain chuẩn**: **Flutter `3.50.1` / Dart `^3.14.0`** (ưu tiên **Flutter Web** có kiểm tra tương thích WebAssembly `--wasm`, dùng chung codebase cho **Android**).
- **Quy ước import Material UI trên Flutter 3.50**:
  - Mọi widget/theme Material (`Scaffold`, `ThemeData`, `ColorScheme`, `TextButton`, `Dialog`, `Icons`, `Colors`, ...) **bắt buộc** import từ `package:material_ui/material_ui.dart` (`material_ui: ^1.11.1` trong `pubspec.yaml`), **không** import `package:flutter/material.dart`.
  - Các thư viện nền tảng không thuộc Material (`package:flutter/foundation.dart`, `package:flutter/services.dart`, `package:flutter/widgets.dart`) vẫn giữ nguyên từ `flutter`.
- **Cấm tuyệt đối `dart:io` trong `lib/`**:
  - Mọi file trong `lib/` phải chạy được trên trình duyệt Web và Wasm. Không dùng `dart:io` (`Platform`, `File`, `HttpDate`, `HttpHeaders`).
  - Chọn file đi qua `FileSelectionGateway` (`Uint8List` bytes), kiểm tra nền tảng qua `kIsWeb` / `defaultTargetPlatform`, parse header HTTP `Date` bằng hàm Dart thuần.
- **Quy ước Dart 3.14 Lints**:
  - Tuân thủ `flutter_lints: ^6.0.0`, bao gồm cú pháp null-aware map/collection element của Dart 3.14 (ví dụ `'progress': ?progress` thay vì `if (progress != null) 'progress': progress`).

---

## 2. Kiến trúc Feature-First MVVM & Ranh giới Layer

- **Chiều phụ thuộc bắt buộc**:
  ```text
  presentation  --->  domain  <---  data
  ```
  Ranh giới này được kiểm tra tự động trong `test/features/architecture_boundary_test.dart`.
- **Quy tắc từng tầng**:
  - `domain/`: **Pure Dart 100%** — chỉ chứa entities, value objects, repository interfaces và use cases phối hợp nhiều bước. **Cấm** import `flutter`, `material_ui`, `flutter_riverpod`, `dio`, `firebase_*`, `go_router`, `shared_preferences` hoặc HTTP DTO.
  - `data/`: Remote data sources, request/response DTOs, mappers và `*RepositoryImpl`. Chuyển đổi mọi `DioException` qua `ApiErrorMapper` thành `Result<T>` / `Failure`; không ném raw HTTP exception lên ViewModel.
  - `presentation/`: Views, widgets, immutable states và Riverpod ViewModels (`Notifier` / `FutureProvider.autoDispose.family`). View/widget chỉ đọc state và gọi hàm trên ViewModel — **không** gọi `Dio` hay data source trực tiếp.
  - `lib/app/di/`: Nơi duy nhất lắp ghép dependency (`core_providers.dart`, `repository_providers.dart`, `session_provider.dart`, `demo_repositories.dart`). Dùng **Riverpod 3** khai báo thủ công; không trộn `StateNotifier` cũ của Riverpod 2 và không thêm `GetIt`/`Bloc` song song.

---

## 3. Bảo mật, Auth, Dual HTTP Clients & Nghiệp vụ Cốt lõi

- **Google-only Authentication & Session**:
  - Web đăng nhập qua `WebGoogleSignInGateway` (`FirebaseAuth.signInWithPopup(GoogleAuthProvider())`) trực tiếp từ thao tác click của người dùng (không tự gọi trong `build` hoặc router `redirect`).
  - Android đi qua `GoogleSignInAndroidGateway` sử dụng OAuth 2.0 **Web Client ID** (`GOOGLE_WEB_CLIENT_ID`), sau đó đổi credential sang Firebase Auth.
  - Có `FirebaseAuth.currentUser` chưa được coi là phiên hợp lệ: bắt buộc gọi `POST /auth/bootstrap` qua `BootstrapSessionUseCase` để lấy Mongo `userId`, `role` và `status` (`SessionPhase`: `initializing` → `unauthenticated` | `bootstrapping` → `active` | `suspended` | `bootstrapError`).
  - Khi nhận `403 USER_SUSPENDED` hoặc đăng xuất, xóa sạch dữ liệu nhạy cảm theo scope tài khoản/workspace và chuyển tới `/suspended` hoặc `/login` (không lặp retry).
- **Chống rò rỉ Token & Secret**:
  - **Tuyệt đối không** lưu ID token, refresh token, invitation token hay presigned URL vào `SharedPreferences` (`SharedPreferencesStore` tự chặn mọi key chứa `token`, `secret`, `auth`, `credential`).
  - `AppLogger` tự động che `Bearer ...`, `token=...`, `X-Amz-Signature=...` và `X-Amz-Credential=...`.
  - Invitation link `/invitations/accept#token=...` phải được đọc vào bộ nhớ tạm (`PendingDestinationStore`) và xóa ngay fragment trên thanh địa chỉ trình duyệt.
- **Tách bạch 2 HTTP Client (`ApiClient` vs `UploadClient`)**:
  - `ApiClient` (`lib/core/network/api_client.dart`): gắn `Authorization: Bearer <Firebase ID Token>` **chỉ** khi trùng origin backend allowlist, cập nhật độ lệch giờ server vào `SystemClock`, single-flight refresh token khi gặp `401` và **chỉ tự retry 1 lần cho `GET`/`HEAD`** (không tự replay `POST`/`PUT`/`PATCH`/`DELETE`).
  - `UploadClient` (`lib/core/network/upload_client.dart`): `Dio` độc lập **không có** `AuthInterceptor` và không log byte body; chỉ gửi `PUT` HTTPS với signed headers lên Cloudflare R2.
- **DisNoteDocument & Immutable Review Snapshot**:
  - `DisNoteDocumentValue` (`lib/shared/domain/models/disnote_document.dart`) giữ nguyên JSON object chuẩn (`format: "disnote-document"`, `schemaVersion: 1`, `id`, `blocks`, `metadata`); không stringify kép, không đổi sang Markdown/HTML, và bảo toàn các block/props mở rộng chưa biết khi cập nhật nội dung.
  - Block ảnh chỉ lưu `props.assetId` (24-hex ObjectId), hiển thị qua `ResolvedTaskAssetImage` bằng download URL ngắn hạn.
  - Màn hình duyệt bài nộp (`/workspaces/:workspaceId/tasks/:taskId/review/:updateId`) bắt buộc đọc `SubmissionSnapshot` bất biến của lần nộp đó, chặn tự duyệt (`self-review`) theo `snapshot.assignees`, và gửi `expectedVersion` theo `task.version` mới nhất.
- **Chế độ Xem trước Giao diện (`DemoMode`)**:
  - `DemoModeNotifier` và bộ `Demo*Repository` trong `lib/app/di/demo_repositories.dart` hoàn toàn tách biệt khỏi `RepositoryImpl` thật, luôn hiển thị thanh cảnh báo vàng `CHẾ ĐỘ DEMO MẪU` trên `PlannerShell`. Không bao giờ trộn dữ liệu giả vào remote data sources hoặc báo cáo Demo Mode là kết quả tích hợp API thật.

---

## 4. Cấu trúc Thư mục & Figma Design System

- `lib/app/`:
  - `bootstrap.dart`, `app.dart`
  - `di/`: `core_providers.dart`, `repository_providers.dart`, `session_provider.dart`, `demo_repositories.dart`
  - `router/`: `app_routes.dart`, `app_router.dart`, `auth_redirect.dart`, `pending_destination.dart`
  - `shell/`: `planner_shell.dart`, `workspace_navigation.dart` (header và tab ngang ở desktop/tablet; dưới `768px` dùng AppBar, menu và Bottom Nav Board/List/Lịch/Cá nhân theo trang Figma đang dùng)
  - `theme/`: `app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_theme.dart`
- `lib/core/`: `constants/`, `l10n/`, `config/`, `error/`, `time/`, `logging/`, `storage/`, `auth/`, `network/`, `platform/`
- `lib/shared/`:
  - `domain/models/`: `page_result.dart`, `user_summary.dart`, `capability_set.dart`, `disnote_document.dart`
  - `presentation/`: `breakpoints.dart`, `content_constraints.dart`, `date_time_formatter.dart`, `progress_formatter.dart`, và các widget nguyên tử (`app_button.dart`, `app_badge.dart`, `app_avatar.dart`, `app_loading.dart`, `app_error_view.dart`, `app_empty_view.dart`, `app_confirm_dialog.dart`, `app_pagination.dart`, `planner_svg_icon.dart`)
- `lib/features/`: `auth/`, `profile/`, `workspaces/`, `topics/`, `tasks/`, `task_updates/`, `task_reviews/`, `assets/`, `github_integrations/`, `admin/`
- `assets/`:
  - `fonts/Lexend-VariableFont_wght.ttf` (`family: Lexend`)
  - `images/mascot_pip_{170,76,56,30}.svg` (linh vật chim cánh cụt **Pip**)
  - `icons/*.svg` (47 icon vector trích xuất trực tiếp từ Figma, truy cập tập trung qua `PlannerAssets` + `PlannerSvgIcon` — tuyệt đối không dùng URL tạm thời của Figma MCP trong code)
- **Palette chuẩn Figma (`AppColors`)**:
  - Cream Base `#FFEFD3`, Warm Canvas `#FAF8F5`, Teal Primary `#6CB0AF` (hover `#5A9E9D`, deep `#2E6161`), Coral Secondary `#F4A89B`, Butter Yellow `#FFF2A8`, Slate Charcoal `#1E293B`, Warm Border `#E2D9C8`.

---

## 5. Cấu hình Môi trường (`--dart-define` & `config/*.json`)

`AppConfig.load()` đọc từ `--dart-define` / `--dart-define-from-file` và fallback về asset `config/<APP_ENV>.json`:

- **Biến ứng dụng**:
  - `APP_ENV`: `development` | `staging` | `production`
  - `API_BASE_URL`: URL tuyệt đối kết thúc bằng `/api/v1` (bắt buộc `https://` khi `APP_ENV != development`)
  - `DEMO_MODE`: `true` | `false` (mặc định `false`)
- **Biến Firebase công khai cho client** (dùng qua `FirebasePublicConfig.tryFromDefines` hoặc sinh `lib/firebase_options.dart` bằng `flutterfire configure`):
  - `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`
  - Tuỳ chọn thêm: `FIREBASE_AUTH_DOMAIN`, `FIREBASE_STORAGE_BUCKET`, `GOOGLE_WEB_CLIENT_ID` (bắt buộc cho Google Sign-In trên Android)

> Lưu ý: Mọi giá trị `--dart-define` và `config/*.json` đều được đóng gói vào client bundle công khai. **Tuyệt đối không** đưa `firebase-service-account.json`, `MONGODB_URI`, `REDIS_URL`, `GITHUB_PRIVATE_KEY` hay `R2_SECRET_ACCESS_KEY` vào `planner-frontend/`.

---

## 6. Lệnh Chạy & Gate Kiểm tra Chất lượng

Luôn chạy lệnh từ thư mục `planner-frontend/`:

```powershell
# Chạy dev trên Chrome
flutter run -d chrome --web-port 8080 --dart-define-from-file=config/development.example.json

# Kiểm tra chuỗi và 4 cổng chất lượng bắt buộc sau mỗi thay đổi code
dart run tool/generate_strings.dart --check
dart run tool/check_strings.dart
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release --dart-define-from-file=config/production.json
```

---

## 7. Quy tắc Commit & An toàn

- Dùng **Conventional Commits**: `<type>(<scope>): <summary>` (`feat`, `fix`, `refactor`, `docs`, `chore`, `test`).
- Không sửa tay `pubspec.lock`; dùng `flutter pub add` / `flutter pub get`.
- Không tạo UI gọi endpoint chưa tồn tại trên `planner-backend`; kiểm tra đối chiếu trong `docs/api_contract.md` trước khi nối API mới.
- Phân biệt minh bạch giữa unit/widget tests dùng fake/demo repository (`flutter test`) với browser/device integration tests chạy live cùng Firebase, backend và Cloudflare R2 thật.

## 8. Chuỗi hiển thị và contract

- Chuỗi UI, thông báo và nhãn truy cập được khai báo trong `lib/core/l10n/app_vi.arb`; gọi qua `AppStrings`. Câu có biến dùng placeholder và hàm được sinh tự động, không nối câu dịch trong widget.
- Sinh lại bằng `dart run tool/generate_strings.dart`, rồi format. Lệnh này đồng bộ cả metadata HTML/PWA. Không sửa tay `app_strings.dart`.
- Mã lỗi, API path và view mode dùng `FailureCodes`, `ApiPaths`, `TaskViewModes`. Trạng thái trong file import dùng contract riêng; không lấy nhãn UI làm wire value.
- Không dịch khóa JSON, enum API, regex, URL, token, nội dung người dùng hay lịch sử ghi nhận từ backend.
- Catalog hiện chỉ có tiếng Việt và các thuật ngữ theo thiết kế; không báo cáo có hỗ trợ chuyển VI/EN.
