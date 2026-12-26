# Kiến trúc Frontend Planner (`planner-frontend`)

## 1. Cấu trúc thư mục thực tế

- `lib/app/`:
  - `bootstrap.dart`, `app.dart`
  - `theme/`: `app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_theme.dart`
  - `router/`: `app_routes.dart`, `app_router.dart`, `auth_redirect.dart`, `pending_destination.dart`
  - `shell/`: `planner_shell.dart`, `workspace_navigation.dart`
  - `di/`: `core_providers.dart`, `repository_providers.dart`, `session_provider.dart`, `demo_repositories.dart`
- `lib/core/`:
  - `config/`: `app_environment.dart`, `app_config.dart` (`AppConfig.load()`, `FirebasePublicConfig.tryFromDefines`)
  - `error/`: `failure.dart`, `result.dart`
  - `time/`: `clock.dart`, `system_clock.dart` (đồng bộ offset từ header `Date` chuẩn RFC-1123 bằng Dart thuần)
  - `logging/`: `app_logger.dart` (tự động che `Bearer`, `token=`, `X-Amz-Signature=`)
  - `storage/`: `preferences_store.dart`, `shared_preferences_store.dart` (chặn lưu mọi key nhạy cảm)
  - `auth/`: `id_token_provider.dart`, `firebase_id_token_provider.dart` (single-flight refresh)
  - `network/`: `request_context.dart`, `api_error_mapper.dart`, `auth_interceptor.dart`, `api_client.dart`, `upload_client.dart`
  - `platform/`: `google_sign_in_gateway.dart`, `google_sign_in_web.dart`, `google_sign_in_android.dart`, `file_selection_gateway.dart`, `external_navigation_gateway.dart`
- `lib/shared/`:
  - `domain/models/`: `page_result.dart`, `user_summary.dart`, `capability_set.dart`, `disnote_document.dart`
  - `presentation/`: `breakpoints.dart`, `content_constraints.dart`, `date_time_formatter.dart`, `progress_formatter.dart`, `planner_svg_icon.dart` (`PlannerAssets`, `PlannerSvgIcon`, `PipMascotBadge`), `app_button.dart`, `app_badge.dart`, `app_avatar.dart`, `app_loading.dart`, `app_error_view.dart`, `app_empty_view.dart`, `app_confirm_dialog.dart`, `app_pagination.dart`
- `lib/features/`: 10 features độc lập (`auth`, `profile`, `workspaces`, `topics`, `tasks`, `task_updates`, `task_reviews`, `assets`, `github_integrations`, `admin`).

## 2. Ánh xạ thiết kế đang dùng sang route

Dùng trang Figma `212:1838` (W01–W31, M01–M26) và flow `247:6271` (A–I), theo [checklist](../../docs/frontend/FIGMA_IMPLEMENTATION_CHECKLIST.md).

| Giao diện | Route | Thành phần |
|---|---|---|
| Welcome, Google Login | `/welcome`, `/login` | WelcomeView, LoginView |
| Dashboard, workspace | `/dashboard`, `/workspaces` | DashboardView, WorkspaceListView |
| Board, List, Calendar, Gantt, My tasks | `/workspaces/:w/tasks?view=...` | WorkspaceBoard, Schedule |
| Task và tiến độ | `/workspaces/:w/tasks/:t`, `.../:t/progress` | TaskDetailView, TaskProgressView |
| Review snapshot | `.../tasks/:t/review/:u` | SubmissionReviewView |
| Hàng đợi review/mở lại/đã xử lý | `.../tasks?view=queue` | TaskReviewQueue |
| Topic, thông báo, import | `.../tasks?view=topics\|notifications\|import` | TopicSettingsView, TaskNotificationsView, TaskImportView |
| Cài đặt workspace | `/workspaces/:w/settings\|members\|repositories` | WorkspaceGeneralView, WorkspaceManagementView |
| Hồ sơ | `/profile` | ProfileView |

PlannerShell dùng header workspace teal và thanh tab ngang ở desktop/tablet. Điện thoại dưới 768 px có AppBar, menu và bốn tab Board/List/Lịch/Cá nhân. Panel task/review rộng 520 px phủ bên phải ở desktop từ 1000 px, chuyển thành trang đầy đủ ở màn hình hẹp. Form, bảng, lịch, Gantt và dialog thích ứng theo không gian khả dụng, bàn phím và cỡ chữ.

TaskToolsRepository nối import jobs, notification reads và review history qua API thật. Các repository demo tách riêng trong app/di. Model domain vẫn là Dart thuần. File download dùng conditional import Web/stub trong core/platform, không dùng dart:io trong lib.

## 3. Quy tắc bất biến

1. **Pure Dart Domain**: `domain/` không import `flutter`, `material_ui`, `flutter_riverpod`, `dio`, `firebase_*` hay DTO HTTP (kiểm tra tự động trong `test/features/architecture_boundary_test.dart`).
2. **SDK Flutter 3.50 & Web/Wasm**: Import Material widgets từ `package:material_ui/material_ui.dart` (không dùng `package:flutter/material.dart`); không import `dart:io` ở bất kỳ file nào trong `lib/`.
3. **MVVM nghiêm ngặt**: `presentation/views/` và `widgets/` không gọi trực tiếp `Dio` hoặc remote data source; mọi tương tác đi qua ViewModel.
4. **Cô lập Scope & DemoMode**: Dữ liệu theo tài khoản/workspace được hủy ngay khi đăng xuất hoặc nhận `403 USER_SUSPENDED`. Bộ `Demo*Repository` chỉ hoạt động khi bật `DemoMode` và luôn hiển thị nhãn cảnh báo rõ ràng.
Các thao tác tạo task, lưu workspace/topic, đọc thông báo và nạp/duyệt snapshot đi qua ViewModel trong từng feature. View giữ controller/form và trạng thái hiển thị; không truy cập repository trực tiếp trong các màn hình này.

## Chuỗi và contract

`core/l10n/app_vi.arb` là nguồn copy; `AppStrings` được sinh thành Dart thuần để domain vẫn không phụ thuộc Flutter/SDK localization. Metadata của web cũng sinh từ catalog. `FailureCodes`, `ApiPaths`, `TaskViewModes` và `TaskImportLimits` giữ các contract không được dịch.

Đã bỏ sidebar cũ, các widget Kanban/List cũ không còn tham chiếu và nhánh thông báo lưu local trùng với API. Admin có View, immutable State và ViewModel riêng; kết quả request được kiểm tra scope tài khoản trước khi cập nhật state.
