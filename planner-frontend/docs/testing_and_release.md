# Kiểm thử & Phát hành Web / Android

## 1. Chạy kiểm thử tự động

Từ thư mục `planner-frontend/`:

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Bộ kiểm thử tự động hiện có trong `test/`:
- `test/core/config_and_document_test.dart`: kiểm tra ràng buộc `AppConfig.parse` (bắt buộc HTTPS ngoài `development`, hậu tố `/api/v1`, từ chối credentials/query/fragment) và bảo toàn block/props chưa biết khi round-trip `DisNoteDocumentValue`.
- `test/features/architecture_boundary_test.dart`: quét toàn bộ file trong `lib/features/*/domain/` để đảm bảo không vi phạm ranh giới Pure Dart (không import `flutter`, `material_ui`, `flutter_riverpod`, `dio`, `firebase_*`, DTO).
- `test/widget_test.dart`: kiểm thử luồng giao diện end-to-end với `PlannerApp` từ màn hình Đăng nhập → kích hoạt Demo Mode → Workspace Kanban → chuyển sang List View phân cấp → mở Chi tiết công việc & Stage Logs.

> **Phân biệt với kiểm thử live E2E**: `flutter test` chạy trong môi trường giả lập widget/unit và không thay thế kiểm thử trình duyệt thật với Google OAuth popup, `planner-backend` live và Cloudflare R2 presigned URL. Khi chạy nghiệm thu live, dùng `integration_test/` cùng ChromeDriver hoặc thiết bị Android trên môi trường Firebase dev.

- `test/responsive_test.dart`: 320, 390, 768, 844×430 và 1440 px; cỡ chữ lớn, bàn phím, bộ lọc, form và import JSON hoàn chỉnh.
- `test/features/task_import_test.dart`: template XLSX/JSON, ngày UTC+7, validate dòng, giới hạn 1000 task và báo cáo CSV.
- `test/widget_test.dart`: thao tác Owner trả bài và duyệt, snapshot cũ chỉ đọc, tab Đã xử lý trên điện thoại/desktop.
- `flutter test --no-pub tool/visual_review.dart`: tạo ảnh render có font Lexend/MaterialIcons trong `build/visual-review/`. Dùng dữ liệu demo; script tách khỏi bộ tests mặc định.

## 2. Build & Triển khai Static Web

```powershell
flutter build web --release --dart-define-from-file=config/production.json
```

- Ứng dụng dùng Path URL Strategy (`usePathUrlStrategy()`) và tương thích WebAssembly (`--wasm` dry-run sạch, không phụ thuộc `dart:io`).
- Cấu hình static host HTTPS (Cloudflare Pages / Nginx / Firebase Hosting):
  - Rewrite các đường dẫn SPA (`/welcome`, `/dashboard`, `/login`, `/suspended`, `/session-error`, `/workspaces/**`, `/join`, `/invitations/accept`, `/integrations/github/callback`, `/profile`, `/admin/users`) về `/index.html`.
  - Không rewrite `/api/**` hoặc các file tĩnh `/assets/**`, `flutter_bootstrap.js`, `main.dart.js` thành HTML.
  - Cấu hình CORS riêng trên cả `planner-backend` (`CORS_ORIGINS`) và bucket Cloudflare R2 (cho phép `PUT`/`GET` từ Web origin với `Content-Type` đã ký).

## Kiểm tra chuỗi

```powershell
dart run tool/generate_strings.dart --check
dart run tool/check_strings.dart
```

`test/core/string_catalog_test.dart` kiểm tra đồng bộ catalog/code sinh, metadata web, placeholder, escaping, ranh giới UI copy và wire value, cùng API paths import/review/assets. `architecture_boundary_test.dart` chặn View truy cập repository provider trực tiếp.

Khi thêm câu mới, khai báo key trong ARB và metadata placeholder, chạy generator rồi format. Không thêm literal vào widget hoặc tự sửa file sinh tự động. Catalog tiếng Việt hiện tại không thay thế kiểm thử chuyển đổi ngôn ngữ, vì ứng dụng chưa cung cấp tính năng đó.
