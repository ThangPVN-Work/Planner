# Planner Flutter — Tài liệu Phát triển & Kiến trúc Frontend

Bộ tài liệu thiết kế và hướng dẫn kỹ thuật cho ứng dụng **`planner-frontend/`** (Flutter Web ưu tiên + hỗ trợ Android), triển khai theo thiết kế [Planner – Figma](https://www.figma.com/design/1t68CVCwEiSqVOYIpgMzce/Planner?node-id=0-1).

## Thứ tự đọc tài liệu

1. **[planner-frontend/AGENTS.md](../../planner-frontend/AGENTS.md)**: Quy tắc kỹ thuật bắt buộc khi sửa code trong `planner-frontend/` (quy ước Flutter `3.50.1` / Dart `^3.14.0`, `package:material_ui/material_ui.dart`, cấm `dart:io` trong `lib/`, ranh giới `presentation → domain ← data`, tách `ApiClient` / `UploadClient`, Figma tokens và 4 cổng kiểm tra).
2. **[Folder Structure & Architecture](PLANNER_FLUTTER_WEB_ARCHITECTURE.md)**: Bản đồ cấu trúc thư mục thực tế, trách nhiệm từng file, sơ đồ phụ thuộc, bảng route `AppRouter`, hệ thống màu/font/icon từ Figma và quy tắc nghiệp vụ cốt lõi.
3. **[Super Guide từ A–Z](PLANNER_FLUTTER_SUPER_GUIDE.md)**: Hướng dẫn triển khai theo từng giai đoạn `F00–F10` (setup, config, HTTP/auth interceptor, Google Sign-In, Riverpod 3, routing, workspace/task/review/assets, kiểm thử và phát hành).
4. **[Tài liệu nội bộ `planner-frontend/docs/`](../../planner-frontend/docs/)**:
   - [architecture.md](../../planner-frontend/docs/architecture.md)
   - [api_contract.md](../../planner-frontend/docs/api_contract.md) — bảng đối chiếu trực tiếp 38 endpoint đã mở và 2 endpoint đang chờ trên `planner-backend`
   - [auth_and_environments.md](../../planner-frontend/docs/auth_and_environments.md)
   - [document_and_assets.md](../../planner-frontend/docs/document_and_assets.md)
   - [testing_and_release.md](../../planner-frontend/docs/testing_and_release.md)
5. **[Backend Super Guide](../backend/PLANNER_BACKEND_SUPER_GUIDE.md)** & **[Database Design](../database/README.md)**: Luôn đối chiếu controller thực tế của backend trước khi mở rộng thêm tích hợp API.

## Công nghệ & Trạng thái hiện tại (04/12/2026)

- **Stack thực tế**: Flutter `3.50.1` / Dart `^3.14.0`, `material_ui: ^1.11.1`, Feature-first MVVM (`presentation → domain ← data`), `flutter_riverpod: ^3.0.0`, `go_router: ^17.0.0`, `dio: ^5.9.0`, `firebase_core` + `firebase_auth` + `google_sign_in`, `flutter_svg`, `file_selector`, `url_launcher`, `shared_preferences`. Không dùng Docker.
- **Trạng thái triển khai**:
  - Đã hoàn thiện `planner-frontend/` với đầy đủ `app/`, `core/`, `shared/`, 10 features nghiệp vụ (`auth`, `profile`, `workspaces`, `topics`, `tasks`, `task_updates`, `task_reviews`, `assets`, `github_integrations`, `admin`), font `Lexend` và 51 SVG vector local từ Figma, cùng `DemoMode` độc lập có gắn nhãn rõ ràng khi chưa cấu hình Firebase client.
  - Đã vượt qua 100% kiểm tra tự động: `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` (unit, architecture boundary & widget tests) và `flutter build web --release --dart-define-from-file=config/production.json` (kèm Wasm dry-run).
  - Các bài kiểm thử tích hợp live end-to-end (Google OAuth thật, `planner-backend` chạy thật, Cloudflare R2 presigned upload/download và GitHub App callback) cần chạy bổ sung trên môi trường đã cấu hình Firebase project và hạ tầng backend tương ứng.
