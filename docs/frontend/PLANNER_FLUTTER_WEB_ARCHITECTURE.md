# Planner Flutter Web — Folder Structure & Architecture

Hướng dẫn code từng bước từ A–Z: [PLANNER_FLUTTER_SUPER_GUIDE.md](PLANNER_FLUTTER_SUPER_GUIDE.md). Quy tắc kỹ thuật cô đọng khi làm việc trực tiếp trong code: [planner-frontend/AGENTS.md](../../planner-frontend/AGENTS.md). Tài liệu hiện tại giữ vai trò bản đồ cấu trúc và nguyên tắc kiến trúc đồng bộ với mã nguồn thực tế trong `planner-frontend/`.

Ngày lập: 02/12/2026 — Cập nhật đồng bộ theo code thực tế: 04/12/2026. Phạm vi: ứng dụng frontend Planner (`planner-frontend/`) dùng **Flutter `3.50.1` / Dart `^3.14.0`** ưu tiên Flutter Web (tương thích WebAssembly) và tổ chức sẵn adapter cho Android. Dự án đã được triển khai đầy đủ 10 features theo thiết kế [Planner – Figma](https://www.figma.com/design/1t68CVCwEiSqVOYIpgMzce/Planner?node-id=0-1) và vượt qua `dart format`, `flutter analyze`, `flutter test`, `flutter build web --release`.

Kiến trúc tham khảo sơ đồ `gearshop-flutter-project-structure.drawio`: giữ tổ chức `app/core/shared/features`, MVVM và chiều phụ thuộc `presentation → domain ← data`; thay domain thương mại điện tử bằng nghiệp vụ Planner với Riverpod 3, Dio 5 và go_router 17.

## 1. Nguồn contract và mục tiêu

- [Backend Super Guide](../backend/PLANNER_BACKEND_SUPER_GUIDE.md), đặc biệt mục 26–38.
- [Database design](../database/README.md), [yêu cầu](../database/requirement-snapshot.md).
- [Document, mention và asset contract](../database/join-and-document-design.md).
- [Progress/evidence/history](../database/task-content-and-update-design.md).

Backend guide có cả endpoint đang thiết kế: phải đối chiếu OpenAPI/code chạy thực trước khi tích hợp. Không coi bảng route trong tài liệu là bằng chứng API đã tồn tại. Không gọi MongoDB, Redis, GitHub private API hoặc R2 bằng server secret từ Flutter.

Mục tiêu: Google-only authentication; quản lý workspace/team; topics; List/Kanban task; nhiều assignee; DisNoteDocument; progress/history; submission/review; R2 assets; kết nối nhiều GitHub repositories; profile và admin giới hạn. Không thêm chat, AI, call, notification/push, đổi mật khẩu hoặc thương mại điện tử.

## 2. Các quyết định kiến trúc

| Hạng mục | Lựa chọn | Lý do và giới hạn |
|---|---|---|
| App | Một Flutter app, feature-first | Feature sở hữu UI, domain và data; web ưu tiên, Android có adapter riêng; cấm `dart:io` trong `lib/` để chạy sạch trên Web & Wasm |
| UI framework (Flutter 3.50) | `material_ui: ^1.11.1` + `flutter_svg: ^2.5.1` | Trên Flutter `3.50.1` / Dart `3.14`, import Material widgets từ `package:material_ui/material_ui.dart` thay vì `package:flutter/material.dart`; render 51 SVG vector local từ Figma |
| UI pattern | MVVM | View render state và phát action; ViewModel xử lý tương tác và orchestration |
| Dependency direction | presentation → domain ← data | Domain không import Flutter, `material_ui`, Riverpod, Dio, Firebase hoặc DTO HTTP (kiểm tra tự động bằng `architecture_boundary_test.dart`) |
| State + DI | `flutter_riverpod: ^3.0.0`, `Notifier` / `FutureProvider.autoDispose.family` | Riverpod providers khai báo thủ công trong `app/di` và ViewModels; không trộn `StateNotifier` cũ của Riverpod 2 hay thêm GetIt/Bloc |
| Routing | `go_router: ^17.0.0` + `usePathUrlStrategy()` | URL trực tiếp, browser back/forward, nested `PlannerShell`, scrub `#token=...` và task deep link |
| HTTP | `dio: ^5.9.0` (`ApiClient` + `UploadClient` tách riêng) | `ApiClient` gắn Bearer theo allowlist origin + đồng bộ giờ server + single-flight refresh cho `GET`/`HEAD`; `UploadClient` trần cho R2 `PUT` |
| Auth | `firebase_core: ^4.3.0`, `firebase_auth: ^6.1.0` | Firebase ID token quản lý bởi SDK; Google là provider duy nhất + `POST /auth/bootstrap` |
| Google native & Platform | `google_sign_in: ^7.2.0`, `file_selector: ^1.0.3`, `url_launcher: ^6.3.3` | Web dùng Firebase popup; Android dùng `GOOGLE_WEB_CLIENT_ID`; chọn file qua bytes `Uint8List` và mở URL ngoài qua gateway |
| Models | Dart immutable classes + DTO/mapper tường minh | Entity không biết JSON; dùng Dart 3.14 sealed classes (`Evidence`, `Result<T>`, `Failure`) và null-aware map elements (`'key': ?value`) |
| Preferences | `shared_preferences: ^2.5.3` | Chỉ lưu view mode/sidebar/preferences không nhạy cảm (`SharedPreferencesStore` tự chặn mọi key chứa `token`/`secret`/`auth`) |
| Document | `DisNoteDocumentValue` (`shared/domain/models/disnote_document.dart`) | Pure Dart canonical JSON (`format: "disnote-document"`, `schemaVersion: 1`) bảo toàn unknown blocks/props khi round-trip, giữ `domain/` độc lập khỏi widget UI |
| Demo Preview Mode | `DemoModeNotifier` + `demo_repositories.dart` | Tách biệt hoàn toàn khỏi `RepositoryImpl` thật, luôn gắn banner vàng `CHẾ ĐỘ DEMO MẪU` để duyệt thiết kế Figma khi chưa cấu hình Firebase client |
| Testing | `flutter_test`, `integration_test` + boundary/widget tests | Kiểm tra ranh giới kiến trúc, `AppConfig`, round-trip `DisNoteDocumentValue`, luồng Login → Kanban → List View → Task Detail → Snapshot Review |

Dependency versions do Flutter SDK thực tế quyết định. Dùng flutter pub add để solver chọn tương thích, review pubspec.lock và commit lockfile của ứng dụng. Không tự ghi mọi package latest vào pubspec.yaml hoặc copy version từ project khác.

### 2.1. Chiều phụ thuộc code và luồng runtime

```mermaid
flowchart TD
  View["View / widgets"] --> VM["ViewModel / UI state"]
  VM --> Port["Domain repositories / use cases"]
  Impl["Data repository implementations"] --> Port
  Impl --> DS["Data sources / DTO mappers"]
  DS --> Infra["Core HTTP / Firebase adapters"]
  DI["App composition / providers"] --> VM
  DI --> Impl
```

Mũi tên biểu diễn dependency code. Khi chạy, ViewModel nhận implementation qua provider nhưng import contract domain. UI không import data repository implementation. `app/di` nối dependency, không chứa rule approve/reopen hoặc xử lý response business.

Use case chỉ thêm cho flow phối hợp như bootstrap session, submit task hoặc upload asset. CRUD đơn giản ViewModel gọi domain repository trực tiếp; không tạo class một dòng cho mọi getter chỉ để đủ tầng.

## 3. Cây thư mục cấp project

Tên repo đề xuất: `planner-frontend`; tên Dart package: `planner_frontend`.

```text
planner-frontend/
  AGENTS.md                               # Engineering guide bắt buộc cho AI agents & devs
  lib/
    main.dart
    firebase_options.dart                 # Tuỳ chọn: do FlutterFire sinh (hoặc dùng FirebasePublicConfig.tryFromDefines)
    app/
      app.dart
      bootstrap.dart
      di/
        core_providers.dart
        demo_repositories.dart            # DemoMode độc lập khớp màn hình Figma (có banner cảnh báo rõ)
        repository_providers.dart
        session_provider.dart
      router/
        app_router.dart
        app_routes.dart
        auth_redirect.dart
        pending_destination.dart
      theme/
        app_theme.dart
        app_colors.dart
        app_typography.dart
        app_spacing.dart
      shell/
        planner_shell.dart
        workspace_navigation.dart
        responsive_shell.dart
    core/
      config/
        app_config.dart
        app_environment.dart
      network/
        api_client.dart
        upload_client.dart
        auth_interceptor.dart
        api_error_mapper.dart
        request_context.dart
      auth/
        id_token_provider.dart
        firebase_id_token_provider.dart
      error/
        failure.dart
        result.dart
      storage/
        preferences_store.dart
        shared_preferences_store.dart
      platform/
        google_sign_in_gateway.dart
        google_sign_in_web.dart
        google_sign_in_android.dart
        file_selection_gateway.dart
        external_navigation_gateway.dart
      time/
        clock.dart
        system_clock.dart
      logging/
        app_logger.dart
    shared/
      domain/
        models/
          page_result.dart
          user_summary.dart
          capability_set.dart
          disnote_document.dart           # Pure Dart canonical JSON (schemaVersion = 1)
      presentation/
        widgets/
          app_avatar.dart
          app_badge.dart
          app_button.dart
          app_loading.dart
          app_error_view.dart
          app_empty_view.dart
          app_confirm_dialog.dart
          app_pagination.dart
          planner_svg_icon.dart           # PlannerAssets (51 SVG local), PlannerSvgIcon, PipMascotBadge
        formatters/
          date_time_formatter.dart
          progress_formatter.dart
        layout/
          breakpoints.dart
          content_constraints.dart
    features/
      auth/
      profile/
      workspaces/
      topics/
      tasks/
      task_updates/
      task_reviews/
      assets/
      github_integrations/
      admin/
  assets/
    images/                               # mascot_pip_{170,76,56,30}.svg
    icons/                                # 47 SVG icons từ Figma Design System
    fonts/                                # Lexend-VariableFont_wght.ttf
  config/
    development.json
    development.example.json
    production.json
    production.example.json
  test/
    core/
      config_and_document_test.dart
    features/
      architecture_boundary_test.dart
    widget_test.dart
  docs/
    architecture.md
    api_contract.md
    auth_and_environments.md
    document_and_assets.md
    testing_and_release.md
  web/
    index.html
    manifest.json
  android/
  analysis_options.yaml
  pubspec.yaml
  pubspec.lock
  README.md
```

Cây thư mục trên phản ánh đúng cấu trúc thực tế đã cài đặt trong `planner-frontend/`. Không tự tạo `firebase_options.dart` bằng placeholder; dùng `flutterfire configure` hoặc truyền cấu hình client công khai qua `FirebasePublicConfig.tryFromDefines` (`--dart-define`). Không sinh thêm `ios/windows/macos/linux` khi chưa chọn nền tảng đó.

### 3.1. Giải thích nhóm thư mục

| Thư mục | Chứa gì | Không đặt ở đây |
|---|---|---|
| app | Bootstrap, theme, routing, shell, composition providers | HTTP DTO, rule quyền backend |
| core | Kỹ thuật dùng chung, HTTP, token gateway, errors, platform | Workspace/task repositories cụ thể |
| shared/domain | Kiểu Dart nhỏ thực sự dùng nhiều feature | Bản sao toàn bộ domain hoặc thư mục utils vô hạn |
| shared/presentation | Widget/layout/formatter dùng lại | Logic submit/review hoặc query API |
| features | UI + nghiệp vụ + data theo chức năng | Truy cập implementation nội bộ của feature khác |
| assets | Ảnh/icon/font tĩnh của app | File task người dùng upload hoặc service-account JSON |
| config | Cấu hình client công khai, examples | Mongo/Redis URI, Firebase private key, GitHub secret, R2 secret |
| test | Unit, DTO, ViewModel, widget tests | Token thật, dữ liệu production |
| integration_test | Luồng xuyên màn hình/dependency test env | Tuyên bố live test khi chỉ dùng fake |

## 4. Cấu trúc một feature — tasks

```text
lib/features/tasks/
  presentation/
    views/
      task_board_view.dart
      task_detail_view.dart
      create_task_view.dart
    view_models/
      task_board_view_model.dart
      task_detail_view_model.dart
    states/
      task_board_state.dart
      task_detail_state.dart
    widgets/
      task_card.dart
      task_list.dart
      kanban_column.dart
      assignee_picker.dart
      task_description_reader.dart
  domain/
    entities/
      planner_task.dart
      task_status.dart
      task_filter.dart
      task_capabilities.dart
    repositories/
      task_repository.dart
    use_cases/
      move_task.dart
  data/
    dtos/
      task_filter_query.dart
    mappers/
      task_mapper.dart
    repositories/
      task_repository_impl.dart
```

| File/nhóm | Trách nhiệm |
|---|---|
| `task_board_view.dart` | Render List phân cấp 3 tầng (`Topic → Task → Submission Proof`) và Kanban trên cùng tập filter; không tự gọi Dio |
| `task_board_view_model.dart` | Load page, đổi filter/search/view, chống stale response theo generation, điều phối `MoveTaskUseCase` |
| `task_board_state.dart` | Immutable state: items/query/cursor/loadStatus/command status/error |
| `task_detail_view.dart` & `task_detail_view_model.dart` | Chi tiết công việc (Figma `04` & `M04`), Stage Logs timeline, cập nhật tiến độ, nộp bài, reopen, chỉnh sửa mô tả DisNote & đính kèm ảnh |
| `planner_task.dart` | Entity typed: `id/key/workspaceId/status/progress/version/assignees/description` |
| `task_repository.dart` | Contract Dart nhận/trả entity/`Result<T>`; không dùng `DioException`/`Response` |
| `task_mapper.dart` & `task_repository_impl.dart` | Map ObjectId string/date/status/`DisNoteDocumentValue` và lỗi HTTP qua `ApiErrorMapper`; bảo toàn unknown blocks trong document |
| `move_task.dart` | Rule phối hợp neighbor/`expectedVersion`/refetch khi conflict; server vẫn quyết định thứ tự cuối |

`request` query/payload nằm ở tầng `data`; ViewModel tạo domain command/value object rồi repository map sang HTTP payload. Không truyền DTO từ widget xuyên domain.

## 5. Feature map đầy đủ cho Planner

Mỗi feature áp dụng cùng `presentation/{views,view_models,states,widgets}`, `domain/{entities,repositories,use_cases}`, `data/{data_sources,dtos,mappers,repositories}` theo đúng độ phức tạp thực tế; không sinh file rỗng chỉ để đủ thư mục.

| Feature | Views / ViewModels thực tế | Entity / repository | Nguồn dữ liệu và action |
|---|---|---|---|
| `auth` | `login_view.dart`, `auth_gate_view.dart` (`SuspendedAccountView`, `SessionBootstrapErrorView`); `login_view_model.dart` | `AuthIdentity`, `PlannerSession`; `AuthRepository` | Google Firebase login, `POST /auth/bootstrap`, `GET /users/me`, `POST /auth/revoke-sessions` |
| `profile` | `profile_view.dart`; `profile_view_model.dart` | `UserProfile`; `ProfileRepository` | Xem/sửa `displayName` (`PATCH /users/me`), thu hồi phiên; không sửa email/role |
| `workspaces` | `workspace_list_view.dart`, `join_workspace_view.dart` (kèm `AcceptInvitationView`), `workspace_settings_view.dart` (`WorkspaceManagementView` 4 tab chuẩn Figma `05`); `workspace_view_model.dart` | `Workspace`, `WorkspaceMember`, `WorkspaceInvitation`; `WorkspaceRepository` | Tạo/sửa workspace, join/rotate/revoke code, invite/accept, leave/remove/transfer ownership |
| `topics` | `topic_view_model.dart` (`workspaceTopicsProvider`, `showTopicFormDialog`) | `Topic`; `TopicRepository` | Tạo/đổi tên topic (`POST`/`PATCH`), hiển thị nhóm trên Kanban & List View (`move` topic đang pending ở backend) |
| `tasks` | `task_board_view.dart`, `task_detail_view.dart`, `create_task_view.dart`; `task_board_view_model.dart`, `task_detail_view_model.dart` | `PlannerTask`, `TaskFilter`, `TaskStatus`, `TaskCapabilities`; `TaskRepository` | Tạo/sửa task, multi-assignee, search, filter, move CAS, List/Kanban |
| `task_updates` | `task_update_tile.dart` (tích hợp trong Stage Logs của `task_detail_view.dart`) | `TaskUpdate`, `TaskUpdateType`; `TaskUpdateRepository` | `start`, `updates` (progress), `reopen`, phân trang lịch sử bất biến |
| `task_reviews` | `submission_review_view.dart` | `SubmissionSnapshot`, `Evidence` (`ImageEvidence`, `LinkEvidence`, `PullRequestEvidence`); `TaskReviewRepository` | Nộp bài (`submissions`), duyệt/yêu cầu sửa/nhận xét (`reviews`) trên snapshot bất biến |
| `assets` | `upload_panel.dart` (`AssetUploadPanel`, `ResolvedTaskAssetImage`, `AssetUploadViewModel`) | `TaskAsset`, `UploadIntent`; `AssetRepository` | `upload-intents` → R2 `PUT` qua `UploadClient` → `complete` → `download-url` |
| `github_integrations` | `github_callback_view.dart`, tab `GitHub Repositories` trong `WorkspaceManagementView`; `github_integration_view_model.dart` | `ConnectedRepository`; `GithubIntegrationRepository` | `installation-link`, `/github/setup`, `repositories/available`, liên kết & gỡ liên kết repo |
| `admin` | `user_admin_view.dart` | `AdminUser`, `UserAccountStatus`; `AdminRepository` | Đổi trạng thái user qua `PATCH /admin/users/:userId/status`; thông báo rõ `GET /admin/users` đang pending ở backend |

Không dựng UI giả gọi API không tồn tại. Khi endpoint chưa mở ở backend (`GET /admin/users`, `POST .../topics/:topicId/move`), ghi rõ trong `planner-frontend/docs/api_contract.md` và khoá/thông báo minh bạch trên UI; dữ liệu mẫu chỉ chạy trong `DemoMode` có banner vàng `CHẾ ĐỘ DEMO MẪU`.

### 5.1. File tiêu biểu ở các feature còn lại

| Feature | File cần có khi triển khai flow |
|---|---|
| auth | `domain/repositories/auth_repository.dart`, `domain/use_cases/bootstrap_session.dart`, `data/data_sources/firebase_auth_data_source.dart`, `data/data_sources/planner_session_data_source.dart`, `data/repositories/auth_repository_impl.dart` |
| workspaces | `domain/use_cases/accept_invitation.dart`, `presentation/states/workspace_scope.dart`, `data/dtos/workspace_dto.dart`, `data/dtos/invitation_dto.dart`, `data/repositories/workspace_repository_impl.dart` |
| task_updates | `domain/entities/task_update.dart`, `domain/entities/update_type.dart`, `data/dtos/task_update_dto.dart`, `presentation/widgets/task_update_tile.dart` |
| task_reviews | `domain/entities/evidence.dart`, `domain/entities/submission_snapshot.dart`, `domain/use_cases/submit_task.dart`, `data/dtos/evidence_dto.dart`, `presentation/widgets/review_snapshot_reader.dart` |
| assets | `domain/use_cases/upload_task_asset.dart`, `data/data_sources/r2_upload_data_source.dart`, `data/data_sources/asset_remote_data_source.dart`, `presentation/states/asset_upload_state.dart` |
| github_integrations | `domain/use_cases/complete_installation.dart`, `data/data_sources/github_integration_remote_data_source.dart`, `presentation/states/installation_state.dart` |

## 6. Cross-feature dependencies và quyền sở hữu state

- Task detail compose timeline/review/upload UI qua composition widget ở app/shell hoặc public presentation entry của từng feature, không import ViewModel nội bộ chéo feature.
- Feature có thể dùng domain contract feature khác nếu quan hệ rõ; không import data/presentation implementation của nhau. App composition nối dependency.
- Auth nắm identity + session hiện tại; profile nắm chỉnh sửa hồ sơ; không tạo hai nguồn sự thật cho current user. Sau PATCH tên phải cập nhật/invalidate session profile.
- Tasks nắm task hiện tại và version. Review/progress trả committed task hoặc invalidate tasks qua app-coordinated refresh; không duy trì bản task mutable độc lập trong cả ba feature.
- Không tạo topic board và task board mỗi bên tự chứa cùng tập task. `topicId` là filter/nhóm trong board.
- Workspace scope luôn mang workspaceId; provider key/cache key gồm accountId + workspaceId + resource/filter. Logout, suspended hoặc bị remove phải xóa state nhạy cảm của scope.

## 7. Quản lý trạng thái bằng Riverpod

| Loại state | Cách quản lý | Vòng đời |
|---|---|---|
| Firebase identity | StreamProvider/adapter auth stream | App scope |
| Planner session | AsyncNotifier + trạng thái bootstrap | Account scope |
| Workspace list | AsyncNotifier/query provider | Account scope, invalidate sau join/create/leave |
| Board/detail/history | Provider family theo scope + typed query | Auto dispose khi màn hình không dùng; giữ draft có chủ đích |
| Form/action | ViewModel state riêng, pending/error theo action | Screen scope; không khóa cả board khi một card đang lưu |
| View/theme/locale | Notifier + PreferencesStore | Persist setting không nhạy cảm |

Phân biệt loading lần đầu, refreshing còn dữ liệu cũ, empty, partial-page error, forbidden, conflict và submitting. Không dùng một biến `isLoading` cho mọi hoạt động. Không expose DioException hoặc raw response cho widgets.

Mỗi search/filter đổi: debounce, cancel request cũ, gắn generation/request identity; chỉ apply response khớp query/account/workspace hiện tại. CancelToken không đủ nếu response đã hoàn tất trước cancel. Ngăn double-submit bằng command lock trong ViewModel; backend vẫn phải xử lý concurrency.

Với auth/installation/review commands, tắt auto retry của provider nếu API quản lý state có side effect. Query GET có thể retry hữu hạn theo lỗi mạng; không để provider retry submit/approve mà user không biết. Dispose hủy request/subscription; async completion không ghi vào provider đã dispose.

## 8. Routing cho Web và deep links

| URL frontend thực tế (`AppRouter`) | Screen | Điều kiện |
|---|---|---|
| `/login` | `LoginView` — Google login & nút xem trước Demo Mode | Public |
| `/suspended` | `SuspendedAccountView` — Thông báo tài khoản bị tạm ngưng | `SessionPhase.suspended` |
| `/session-error` | `SessionBootstrapErrorView` — Thử lại kết nối bootstrap | `SessionPhase.bootstrapError` |
| `/invitations/accept#token=...` | `AcceptInvitationView` — Capture & scrub fragment trước khi xác nhận | Token một lần trong bộ nhớ tạm |
| `/integrations/github/callback` | `GithubCallbackView` — Hoàn tất cài đặt GitHub App (`?state=...&installation_id=...`) | Google auth + valid server state |
| `/workspaces` | `WorkspaceListView` — Danh sách không gian làm việc | Session active (bên trong `PlannerShell`) |
| `/join` | `JoinWorkspaceView` — Nhập mã tham gia | Session active |
| `/workspaces/:workspaceId/tasks` | `TaskBoardView` — Kanban & List View (`?view=kanban\|list&topicId=...&q=...&overdue=true`; tự redirect từ `/board` cũ) | Member |
| `/workspaces/:workspaceId/tasks/new` | `CreateTaskView` — Tạo công việc mới (`?topicId=...`) | Member; khai trước `:taskId` |
| `/workspaces/:workspaceId/tasks/:taskId` | `TaskDetailView` — Chi tiết công việc & Stage Logs | Member; F5 tải lại đúng task từ ID |
| `/workspaces/:workspaceId/tasks/:taskId/review/:updateId` | `SubmissionReviewView` — Đọc & duyệt `SubmissionSnapshot` bất biến | Member; backend kiểm policy reviewer |
| `/workspaces/:workspaceId/repositories` | `WorkspaceManagementView` (tab GitHub Repositories; hỗ trợ cả alias `/integrations/github`) | Member / Owner |
| `/workspaces/:workspaceId/members` | `WorkspaceManagementView` (tab Thành viên & Phân quyền) | Member |
| `/workspaces/:workspaceId/settings` | `WorkspaceManagementView` (tab Cài đặt bảo mật & Chuyển quyền) | Owner UX guard + server check |
| `/profile` | `ProfileView` — Hồ sơ cá nhân & quản lý phiên | Session active |
| `/admin/users` | `UserAdminView` — Quản trị trạng thái người dùng hệ thống | Admin; không suy ra membership từ admin role |

URL frontend không đồng nghĩa API URL. Không dùng `router.extra` làm nguồn duy nhất cho task/workspace vì refresh/deep link sẽ mất object. URL chứa resource IDs và query công khai; không chứa ID token, private key hoặc signed download URL.

Router redirect chỉ đọc state: initializing → auth pending → bootstrap pending → active/suspended/error. Không gọi API liên tục từ redirect. Giữ pending destination nội bộ, kiểm allowlist path, tránh open redirect. Login xong quay về trang đích; bootstrap lỗi mạng không đẩy người dùng về login giả.

Đường dẫn có token fragment phải được capture/validate và scrub khỏi address bar trước chuyển tiếp; không bật hash URL routing vì fragment đã dùng invitation token. Dùng path URL strategy trên Web và cấu hình hosting fallback về index.html cho các route app; API/static files không bị rewrite thành HTML. Refresh task URL, back/forward, mở tab mới đều phải test.

## 9. Google authentication và session flow

1. Bootstrap Firebase bằng `DefaultFirebaseOptions.currentPlatform` và ProviderScope.
2. Web gọi Firebase Google popup từ user gesture; không tự mở popup trong build/redirect. Android đi qua GoogleSignInGateway riêng rồi đổi credential sang Firebase session.
3. Auth SDK trả Firebase user; app gọi POST `/auth/bootstrap` bằng Firebase ID token.
4. Nhận Mongo user `id`, status, role và memberships; tạo session active. Firebase UID và Mongo user ID là hai định danh khác nhau.
5. API interceptor lấy token từ IdTokenProvider mỗi request API đã auth; không hardcode hoặc tự cache token vĩnh viễn.
6. 401: refresh token single-flight cho các request đồng thời; retry một lần cho GET/read an toàn. Command POST/PUT/PATCH không tự replay trừ khi contract bảo đảm chưa ghi/idempotent; hỏi user hoặc refetch khi kết quả chưa rõ.
7. 403 suspended: clear scope data, hiển thị suspended, không refresh loop. 404 task ngoài workspace không làm lộ task. Logout gọi Firebase signOut, native adapter nếu cần và xóa account-scoped state.

Firebase SDK quản lý persistence; không tự lưu ID token/refresh token vào shared_preferences/localStorage/secure_store wrapper. Web persistence có thể chọn local/session theo sản phẩm và máy dùng chung; đó không biến browser thành nơi giữ secret backend. `revoke-sessions` cần recent auth và token revocation policy của backend, khác logout cục bộ.

## 10. API client, DTO, error và concurrency

`api_client.dart` có baseUrl kết thúc `/api/v1`, timeouts và request correlation. Path feature tương đối như `/workspaces/...`, không lặp `/api/v1`. Auth interceptor chỉ gắn token cho allowlist backend origin; không follow redirect mang credential sang host khác.

`upload_client.dart` là Dio instance KHÔNG có auth interceptor/log body của API: chỉ gửi signed headers cần thiết lên R2. Không gửi Firebase Authorization tới signed upload URL.

| HTTP/code | UI behavior |
|---|---|
| 400 VALIDATION_FAILED | Map lỗi field từ details đã sanitize; giữ form |
| 401 INVALID_ID_TOKEN | Refresh/re-auth theo quy tắc, không infinite retry |
| 403 USER_SUSPENDED/FORBIDDEN | Màn hình trạng thái hoặc action denied, không giả thành công |
| 404 RESOURCE_NOT_FOUND | Màn hình không truy cập được, dọn cache scope liên quan |
| 409 TASK_VERSION_CONFLICT/STALE_SUBMISSION | Giữ draft, refetch, cho user xem thay đổi; không auto overwrite |
| 413/422 | Nêu giới hạn document/file hoặc contract không hỗ trợ |
| 429 | Hiển thị retry time từ Retry-After, không spam request |
| 503/timeout | Cho retry có chủ đích; command timeout có thể đã commit, refetch trước gửi lại |

DTO map ISO Date UTC → DateTime, Mongo IDs → String, Decimal128 position transport → String; frontend không tính vị trí cuối bằng double. `expectedVersion` lấy từ committed task. Unknown status/schema không âm thầm map sang todo hoặc discard document blocks.

Ví dụ contract domain Dart thuần (minh họa, không phải toàn bộ implementation):

```dart
abstract interface class TaskRepository {
  Future<Result<PlannerTask>> getTask({
    required String workspaceId,
    required String taskId,
  });

  Future<Result<PlannerTask>> moveTask(MoveTaskCommand command);
}

final class MoveTaskCommand {
  const MoveTaskCommand({
    required this.workspaceId,
    required this.taskId,
    required this.expectedVersion,
    this.topicId,
    this.beforeId,
    this.afterId,
    this.standalone = false,
  });

  final String workspaceId;
  final String taskId;
  final int expectedVersion;
  final String? topicId;
  final String? beforeId;
  final String? afterId;
  final bool standalone;
}
```

Result/PlannerTask phải được định nghĩa trong các file tương ứng; không copy snippet này thành file độc lập rồi coi là compile được. Data implementation map MoveTaskCommand sang request DTO, map error sang Failure, không throw DioException qua domain.

## 11. Các luồng nghiệp vụ phải thể hiện đúng

### 11.1. Workspace/team

Owner là membership capability, không phải role hệ thống. Session role=admin không cho phép đọc task mọi workspace. Không tự sửa arrays owner/member trên client rồi gửi Mongo update. Rotate/revoke mã join không tự remove member cũ; UI phải nói đúng tác dụng. Invitation token chỉ hiển thị/chia sẻ một lần; không log, không đưa analytics.

Member leave; owner phải transfer trước; remove/leave có thể bị chặn bởi task in_review hoặc giới hạn transaction backend. Dialog phải hiển thị lý do từ code, không optimistic xóa user trước khi server xác nhận.

### 11.2. Task board và kéo thả

List và Kanban dùng cùng query/entity; view preference lưu local, filters/search có thể share bằng URL. Mọi status là todo/in_progress/in_review/done. Progress 100 không tự chuyển done. DueAt < serverNow với status todo/in_progress mới overdue; FE hiển thị theo serverNow và đồng hồ offset, không quyết định nghiệp vụ từ đồng hồ máy người dùng.

Kéo thả trong topic đổi order; giữa topic đổi topicId/standalone và neighbors + expectedVersion. Kéo thả qua cột status không PATCH status tùy ý: mở đúng start/submit/review/reopen flow, có summary/evidence. Nếu chưa hỗ trợ flow thì không cho thả giữa status columns. Có menu/keyboard action thay drag-and-drop cho touch/a11y.

Optimistic move chỉ là preview cục bộ, rollback/refetch khi 409; phản hồi stale không được ghi đè thao tác move mới hơn. Khi edit title/description giữ draft ở scope task; chuyển route có cảnh báo unsaved, không persist document nhạy cảm vào preferences mặc định.

### 11.3. Progress, submission và review

Start/progress/submit chỉ assignee active. Submission evidence gồm image/link/pull_request, không ép PR. `task_updates.update_type` khác `tasks.status` và `evidence.type`. currentUpdateId không phải event cuối timeline; timeline paginate theo taskVersion.

Review đọc immutable submission snapshot, không render task.description hiện tại thành bản đã nộp. Comment update không tự done. Approve/request changes cần updateId hiện tại và expectedVersion mới nhất; tự review bị chặn theo snapshot.assignee. Khi in_review/done, sửa nội dung/assignment theo reopen policy backend. Sau request changes cần resubmit trước approve lại. PR merge không tự done.

### 11.4. DisNoteDocument và upload

Giữ object canonical JSON, không stringify description riêng, không đổi sang HTML/Markdown; SDK version cùng backend. Dùng adapter domain document value để domain không import Flutter widget của SDK. Nếu actual SDK model phụ thuộc Flutter, giữ nó ở presentation/data boundary và dùng JSON value đã validate ở domain.

Flow ảnh: tạo task chưa ảnh → upload intent → PUT bằng upload client riêng → complete → nhận assetId → chèn block image props.assetId → PATCH description với expectedVersion. Không chèn signed URL làm nguồn lưu vĩnh viễn. Lấy download URL khi cần render; hết hạn lấy lại có giới hạn, không loop trên permission denied.

assets state phân biệt selected/uploading/finalizing/ready/failed/cancelled; retry complete giữ intent khi còn hợp lệ; API thất bại sau PUT không coi asset usable. Mention label chỉ hiển thị, entityId là user Mongo ID; frontend picker lọc workspace members nhưng backend validate lại. Không xóa ảnh từ storage chỉ vì user gỡ block: history/snapshot vẫn tham chiếu.

### 11.5. GitHub callback

Frontend xin installation-link qua API owner, điều hướng GitHub rồi nhận callback installationId/state. Nếu mất Google session, hoàn tất Google auth trước gọi setup API kèm Bearer; không tin installationId/state tự chứng minh quyền. Không lưu GitHub App private key/installation token trong FE. Backend có thể yêu cầu proof authorization bổ sung: UI xử lý pending/denied, không hiển thị connected trước xác nhận.

## 12. Responsive, accessibility và hiệu năng Web

Breakpoint đề xuất: compact <768 logical px, medium 768–1199, expanded >=1200; kiểm bằng constraints, không suy từ loại thiết bị. Expanded có sidebar/board; compact dùng drawer và task detail full-screen; cùng ViewModel/domain. Test zoom 200%, text scaling, màn hình nhỏ và bàn phím.

Keyboard focus, tab order, semantics label, contrast, error gần field; không chỉ dùng màu cho deadline/status. Virtualize danh sách dài, paginate history/board, giới hạn ảnh decode theo kích thước preview; không build toàn bộ workspace vào một Column. Đo DevTools trước khi tối ưu; không cam kết FPS/load time khi chưa đo.

Web app authenticated không cần giả định SSR/SEO landing page. Flutter Web app và landing page quảng bá là hai deliverable khác nhau. Không thêm offline write queue/service worker cache API riêng khi chưa thiết kế conflict/security; mất mạng giữ draft trong bộ nhớ và cho retry có chủ đích. Không cache signed URL/token vào browser cache do app tự quản.

### 12.1. Figma Design System, Responsive Shell và Local Assets

Ứng dụng đồng bộ trực tiếp với file thiết kế [Planner – Figma](https://www.figma.com/design/1t68CVCwEiSqVOYIpgMzce/Planner?node-id=0-1):

- **Bảng màu (`lib/app/theme/app_colors.dart`)**:
  - Nền ấm chủ đạo: Cream Base `#FFEFD3`, Warm Canvas `#FAF8F5`, Surface `#FFFFFF`, Warm Border `#E2D9C8`.
  - Màu thương hiệu & ngữ nghĩa: Teal Primary `#6CB0AF` (hover `#5A9E9D`, dark `#2E6161`), Coral Secondary `#F4A89B` (urgent `#D9614D`), Butter Yellow `#FFF2A8` (amber ink `#8C5926`), Slate Charcoal `#1E293B`.
- **Typography (`lib/app/theme/app_typography.dart`)**:
  - Đóng gói sẵn biến thể font **Lexend** (`assets/fonts/Lexend-VariableFont_wght.ttf`) để hiển thị đồng nhất trên mọi trình duyệt mà không phụ thuộc tải font mạng lúc runtime.
- **Tài nguyên Vector (`lib/shared/presentation/widgets/planner_svg_icon.dart`)**:
  - Toàn bộ **51 file SVG** (4 kích thước linh vật chim cánh cụt **Pip** `mascot_pip_{170,76,56,30}.svg` và 47 icon Lucide/thương hiệu) được lưu cục bộ trong `assets/images/` và `assets/icons/`, truy cập qua `PlannerAssets`, `PlannerSvgIcon` và `PipMascotBadge`. Tuyệt đối không nhúng URL asset tạm thời của Figma MCP.
- **Ba chế độ `ResponsiveShell` (`lib/app/shell/responsive_shell.dart` & `planner_shell.dart`)**:
  - **Expanded (`>= 1200px`, Figma `02` / `03`)**: Sidebar mở rộng `250px` hiển thị switcher Workspace, điều hướng chính, cây Topic và nút thu gọn.
  - **Medium (`768px – 1199px` hoặc khi người dùng thu gọn, Figma `03b`)**: Mini-sidebar `68px` chỉ hiển thị icon có tooltip/badge.
  - **Compact (`< 768px`, Figma `M01` / `M02` / `M04` / `M06`)**: Header gọn mở Drawer điều hướng + thanh Bottom Navigation 4 tab cố định (`Bảng việc`, `Tạo mới`, `GitHub`, `Hồ sơ`).

## 13. Tạo project và khung thư mục tham chiếu

> **Ghi chú trạng thái**: Thư mục `planner-frontend/` trong workspace đã được tạo và cài đặt đầy đủ dependencies thực tế — **không** chạy `flutter create` đè lên thư mục hiện có. Phần dưới giữ lại để tham chiếu quy trình khởi tạo chuẩn.

```powershell
flutter create --project-name planner_frontend --platforms web,android planner-frontend
cd planner-frontend
flutter pub add flutter_riverpod go_router dio firebase_core firebase_auth google_sign_in shared_preferences file_selector flutter_svg url_launcher material_ui
```

Flutter create đã tạo flutter_test, flutter_lints và bộ platform files; thêm SDK integration_test vào dev_dependencies:

```yaml
dev_dependencies:
  integration_test:
    sdk: flutter
```

Merge vào dev_dependencies đang có, không tạo hai khóa YAML trùng. Tên các packages là lựa chọn ở mục 2, không bảo đảm resolver của SDK cũ tương thích; kiểm flutter --version/flutter pub outdated và điều chỉnh SDK có chủ đích nếu solver lỗi.

Đoạn PowerShell sau chỉ tạo thư mục, không tạo class/file Dart giả:

```powershell
$folders = @(
  'lib/app/di', 'lib/app/router', 'lib/app/theme', 'lib/app/shell',
  'lib/core/config', 'lib/core/network', 'lib/core/auth', 'lib/core/error',
  'lib/core/storage', 'lib/core/platform', 'lib/core/time', 'lib/core/logging',
  'lib/shared/domain/models', 'lib/shared/presentation/widgets',
  'lib/shared/presentation/formatters', 'lib/shared/presentation/layout',
  'assets/images', 'assets/icons', 'assets/fonts', 'config', 'tool',
  'test/support', 'test/core', 'integration_test', 'docs'
)
$features = @(
  'auth', 'profile', 'workspaces', 'topics', 'tasks', 'task_updates',
  'task_reviews', 'assets', 'github_integrations', 'admin'
)
$layers = @(
  'presentation/views', 'presentation/view_models', 'presentation/states',
  'presentation/widgets', 'domain/entities', 'domain/repositories',
  'data/data_sources', 'data/dtos', 'data/repositories'
)
foreach ($feature in $features) {
  foreach ($layer in $layers) {
    $folders += "lib/features/$feature/$layer"
  }
  $folders += "test/features/$feature"
}
foreach ($folder in $folders) {
  New-Item -ItemType Directory -Path $folder -Force | Out-Null
}
```

Domain use_cases và data/mappers tạo khi phát sinh theo mục 4–5. Thư mục rỗng không được Git track; thêm file implementation khi làm feature, không sinh test rỗng để có màu xanh.

Firebase CLI/FlutterFire chạy sau khi đăng ký Firebase project/app:

```powershell
npm install --global firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=web,android
```

Chọn cùng Firebase project với backend môi trường đó. Web: bật Google provider, authorized domains. Android: applicationId đã thống nhất, SHA-1 debug/release/Play signing và google-services.json tương ứng; nếu chưa chốt package name, chốt trước flutterfire configure. Service-account JSON không copy vào frontend. Chi tiết trong backend guide mục 10.

## 14. Config và môi trường

`config/development.example.json` chỉ chứa public settings:

```json
{
  "APP_ENV": "development",
  "API_BASE_URL": "http://localhost:3000/api/v1",
  "DEMO_MODE": false
}
```

`AppConfig.load()` (`lib/core/config/app_config.dart`) đọc giá trị ưu tiên từ `--dart-define` / `--dart-define-from-file` (`APP_ENV`, `API_BASE_URL`, `DEMO_MODE`), và nếu chưa truyền `--dart-define` thì tự động fallback đọc từ asset `config/<APP_ENV>.json` (mặc định `config/development.json`), sau đó kiểm tra chặt chẽ scheme, authority, hậu tố `/api/v1` và yêu cầu bắt buộc `https://` khi `APP_ENV != development`.

Đối với Firebase client, `bootstrap.dart` hỗ trợ cả `DefaultFirebaseOptions.currentPlatform` (sinh bởi `flutterfire configure`) lẫn `FirebasePublicConfig.tryFromDefines` đọc các khóa công khai từ `--dart-define`: `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_AUTH_DOMAIN`, `FIREBASE_STORAGE_BUCKET` và `GOOGLE_WEB_CLIENT_ID` (dành cho Android). `--dart-define` và JSON config được compile vào client bundle công khai — tuyệt đối không dùng làm secret store.

```powershell
flutter run -d chrome --web-port 8080 --dart-define-from-file=config/development.example.json
flutter build web --release --dart-define-from-file=config/production.json
```

`production.json` tạo riêng theo deployment, không trỏ localhost; JSON ví dụ chưa đủ để build production thật. Firebase options phải khớp môi trường (file options do FlutterFire tạo riêng cho từng project khi tách dev/prod); đổi API_BASE_URL không tự đổi Firebase project. Document quy trình chọn options trong auth_and_environments.md trước release.

Server static host phục vụ build/web với HTTPS và fallback path như mục 8. Không yêu cầu Docker. Android emulator không dùng localhost máy host giống browser; dùng endpoint truy cập được theo môi trường và kiểm chính sách HTTP/TLS trên Android, ưu tiên development HTTPS.

## 15. Kiểm thử và tiêu chí nghiệm thu kiến trúc

| Nhóm | Test bắt buộc có giá trị |
|---|---|
| Config/DTO | Sai URL/config; UTC/date/status/ID; unknown document schema; không mất props |
| Auth | Session initializing/bootstrap failure; token single-flight; logout clear cache; suspended không retry loop |
| ViewModel | Query race; dispose; double submit; 409 giữ draft; timeout không replay command mù |
| Widget | Loading/empty/error/permission/conflict; keyboard focus; responsive; List/Kanban cùng filter |
| Workspace | Join/accept/rotate/transfer/leave, owner guard; backend denied vẫn được thể hiện đúng |
| Task/review | Multi-assignee; task 100% chưa done; stale snapshot/self-review; in_review edit lock |
| Assets | Upload không mang Firebase header; fail complete; signed URL expiry; cross-task ref bị từ chối |
| Router | Refresh nested URL, back/forward, invalid IDs, pending destination, invitation fragment, callback login |
| Integration | Hai Google accounts dev: owner/member task → upload → submit → reviewer khác approve |
| Build/release | Flutter analyze/test/build web; config prod + routing fallback + CORS smoke test |

Lệnh kiểm tra nền tảng bắt buộc từ thư mục `planner-frontend/`:

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release --dart-define-from-file=config/production.json
```

Trạng thái kiểm chứng hiện tại trên `planner-frontend/` (Flutter `3.50.1` / Dart `3.14.0`):
- `dart format --output=none --set-exit-if-changed lib test`: **0 file thay đổi (Pass)**.
- `flutter analyze`: **No issues found (Pass)**.
- `flutter test`: **9/9 bài kiểm thử đạt** (`test/core/config_and_document_test.dart`, `test/features/architecture_boundary_test.dart`, `test/widget_test.dart`).
- `flutter build web --release --dart-define-from-file=config/production.json`: **Build `build/web` và kiểm tra Wasm dry-run thành công (Pass)**.

Lưu ý: khi bổ sung thư mục `integration_test/`, thêm `integration_test` vào lệnh `dart format` và chạy với ChromeDriver / thiết bị Android thật trên môi trường dev Firebase + backend live; luôn tách biệt báo cáo kiểm thử unit/widget với kiểm thử tích hợp live end-to-end.

Gate trước bàn giao: không import Dio/Firebase từ domain; không gọi API từ View; không data import chéo feature; toàn bộ sensitive action server-confirmed; no token cache thủ công; refresh deep links hoạt động; generator files dùng đúng nền tảng; analyze/test/build đạt bằng log thực.

## 16. Trình tự triển khai đề xuất

| Bước | Phần làm | Gate |
|---|---|---|
| 1 | Bootstrap/config/theme/router/shell, core HTTP/errors | Run Web, nested route refresh, public config validated |
| 2 | Google auth + bootstrap/profile | Google Web login thật, suspended/logout/cache scope tests |
| 3 | Workspace/team/invitations/settings | Join/transfer/permissions và deep link |
| 4 | Topics + task board/detail/filter/assign/move | List/Kanban cùng dữ liệu; CAS conflict |
| 5 | DisNoteDocument + R2 assets | Round-trip JSON, upload/complete/render ảnh |
| 6 | Progress/history/submission/review | Hai accounts, immutable snapshot và stale-review tests |
| 7 | GitHub integrations + admin theo API sẵn có | Callback/proof/denied cases; admin không bypass tenant |
| 8 | Android adapters + release hardening | Google Android, touch/a11y, Web deploy smoke và regression |

Tài liệu API trong repo frontend ghi endpoint implemented/pending, request/response/error ví dụ đã sanitize, operationId/spec version. Nếu backend đổi contract, cập nhật DTO/tests/docs cùng thay đổi, không hardcode workaround ở widget.

## 17. Nguồn kỹ thuật chính thức

- Flutter architecture: https://docs.flutter.dev/app-architecture/guide
- Flutter recommendations: https://docs.flutter.dev/app-architecture/recommendations
- Flutter routing: https://docs.flutter.dev/ui/navigation
- go_router: https://pub.dev/packages/go_router
- Riverpod providers: https://riverpod.dev/docs/concepts2/providers
- Riverpod 3 migration/retry considerations: https://riverpod.dev/docs/3.0_migration
- Dio: https://pub.dev/packages/dio
- Firebase Flutter setup: https://firebase.google.com/docs/flutter/setup
- Google sign-in Flutter: https://firebase.google.com/docs/auth/flutter/federated-auth
- Flutter Web integration testing: https://docs.flutter.dev/testing/integration-tests/running

Các tài liệu chính thức hỗ trợ việc tách UI/data, repositories và URL routing; cây thư mục, feature map, chọn Riverpod và policy Planner trong tài liệu này là thiết kế đề xuất cho project, không phải cấu trúc bắt buộc của Flutter.
