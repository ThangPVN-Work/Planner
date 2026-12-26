# Đối chiếu API Contract (`planner-backend` ↔ `planner-frontend`)

Đối chiếu trực tiếp với các controller thực tế trong `planner-backend/src/modules/*/presentation/*.controller.ts` (prefix `/api/v1`).

## 1. Các Endpoint đã triển khai thực tế (`Implemented`)

| Nhóm | Method & Path | Tích hợp ở Frontend |
|---|---|---|
| Auth & Profile | `POST /auth/bootstrap` | `PlannerSessionDataSource.bootstrap` |
| Auth & Profile | `GET /users/me` | `PlannerSessionDataSource.fetchMe`, `ProfileRemoteDataSource.getMe` |
| Auth & Profile | `PATCH /users/me` | `ProfileRemoteDataSource.patchDisplayName` |
| Auth & Profile | `POST /auth/revoke-sessions` | `PlannerSessionDataSource.revokeSessions` |
| Admin | `PATCH /admin/users/:userId/status` | `AdminRemoteDataSource.patchUserStatus` |
| Workspaces | `POST /workspaces`, `GET /workspaces` | `WorkspaceRemoteDataSource` |
| Workspaces | `POST /workspaces/join` | `WorkspaceRemoteDataSource.joinByCode` |
| Workspaces | `GET /workspaces/:workspaceId`, `PATCH /workspaces/:workspaceId` | `WorkspaceRemoteDataSource` |
| Workspaces | `GET /workspaces/:workspaceId/members`, `DELETE /workspaces/:workspaceId/members/:userId` | `WorkspaceRemoteDataSource` |
| Workspaces | `GET /workspaces/:workspaceId/join-code`, `POST .../rotate`, `DELETE .../join-code` | `WorkspaceRemoteDataSource` |
| Workspaces | `POST /workspaces/:workspaceId/leave`, `POST .../ownership-transfer` | `WorkspaceRemoteDataSource` |
| Invitations | `POST /workspaces/:workspaceId/invitations`, `GET .../invitations`, `DELETE .../:invitationId` | `WorkspaceRemoteDataSource` |
| Invitations | `POST /workspace-invitations/accept` | `WorkspaceRemoteDataSource.acceptInvitation` |
| Topics | `POST /workspaces/:workspaceId/topics`, `GET .../topics`, `PATCH .../topics/:topicId` | `TopicRemoteDataSource` |
| Tasks | `POST /workspaces/:workspaceId/tasks`, `GET .../tasks`, `GET .../tasks/:taskId`, `GET .../tasks/by-key/:key` | `TaskRemoteDataSource` |
| Tasks | `PATCH /workspaces/:workspaceId/tasks/:taskId`, `PUT .../:taskId/assignees`, `POST .../:taskId/move` | `TaskRemoteDataSource` |
| Task Updates | `POST .../:taskId/start`, `POST .../:taskId/updates`, `GET .../:taskId/updates`, `GET .../:taskId/updates/:updateId`, `POST .../:taskId/reopen` | `TaskUpdateRepositoryImpl` |
| Task Reviews | `POST .../:taskId/submissions`, `POST .../:taskId/reviews`, `GET .../:taskId/reviews` | `TaskReviewRepositoryImpl` |
| R2 Assets | `POST .../assets/upload-intents`, `POST .../assets/complete`, `GET .../assets`, `POST .../assets/:assetId/download-url` | `AssetRemoteDataSource` + `R2UploadDataSource` |
| GitHub | `POST /workspaces/:workspaceId/github/installation-link`, `GET /github/setup`, `GET .../repositories/available`, `POST .../repositories`, `GET .../repositories`, `DELETE .../repositories/:githubId` | `GithubIntegrationRemoteDataSource` |

## 2. Các Endpoint chưa mở ở Backend (`Pending`)

| Nhóm | Endpoint dự kiến | Cách xử lý trên UI hiện tại |
|---|---|---|
| Admin | `GET /admin/users` | Hiển thị thông báo rõ ràng trên `UserAdminView`; cho phép Admin cập nhật trạng thái trực tiếp theo Mongo `userId` qua `PATCH /admin/users/:userId/status`. |
| Topics | `POST /workspaces/:workspaceId/topics/:topicId/move` | Chưa gọi API giả; hỗ trợ tạo/đổi tên Topic và sắp xếp task trong/giữa các Topic. |

## Luồng web, duyệt và import

- Task có thêm `startAt`, `priority` (low, medium, high, urgent), `labels`, `reopenRequest`, `importBatch`, `externalId`. Ngày giờ API là ISO UTC, lịch hiển thị UTC+7.
- `POST /workspaces/:workspaceId/tasks/:taskId/workflow` nhận `action`, `summary`, `expectedVersion`. Assignee có thể `withdraw` khi đang review (progress 0–99), `request` khi Done, `cancel` yêu cầu của mình. Owner có thể `approve`, `reject` hoặc `reopen` trực tiếp khi không có yêu cầu. Với request/reopen chọn `target` in_progress (0–99) hoặc in_review (100). Mở lại để review tạo snapshot mới từ bản nộp cũ.
- Lưu 100% vẫn giữ in_progress. Nộp cần có minh chứng. Chỉ owner ngoài danh sách được giao trong snapshot mới có thể quyết định duyệt hoặc trả bài.
- Import owner nhận XLSX/JSON tối đa 10 MB, 1000 dòng. `GET /workspaces/:workspaceId/imports`, `GET .../imports/:jobId` và `PUT .../imports/:jobId` lưu/tải cấu hình ghép cột, định dạng ngày, nội dung dòng, lỗi, trạng thái tạo và version trong collection `task_import_jobs`. PUT dùng `expectedVersion`; server đối chiếu task đã lưu và không tin cờ saved do client gửi.
- `POST /workspaces/:workspaceId/imports/:jobId/tasks` tạo từng dòng thuộc lô đã lưu, kiểm tra owner và mã dòng. Rate limit riêng 1100/phút hỗ trợ lô 1000 dòng. Dùng `importBatch`, `clientRequestId` cố định và `externalId` duy nhất trong workspace nếu có. `initialProgress` 0–99 khởi tạo In Progress. Thử lại giữ nguyên mã dòng, lịch sử và báo cáo vẫn tải được sau khi mở lại trang.
- Workspace PATCH nhận thêm `description`, `timezone: Asia/Ho_Chi_Minh`, `weekStartsOn: 0|1`, `labels`. Topic POST/PATCH nhận `description`, `color: butter|teal|green|coral|red|neutral`. Topic PATCH cần `expectedWorkspaceVersion`; workspace PATCH cần `expectedVersion`.
- Members trả thêm `workspaceRole` và `joinedAt` nếu có lịch sử tham gia.
- `GET /workspaces/:workspaceId/notifications` tổng hợp sự kiện task, quá hạn và thành viên tham gia; `PUT .../notifications/read` với `id` đánh dấu một mục hoặc body rỗng để đánh dấu tất cả. Trạng thái đọc lưu theo tài khoản/workspace.
- `GET .../review-history` trả tối đa 200 sự kiện đã duyệt/trả bài/mở lại/từ chối/hủy, gồm hành động của chính người xem. Owner xem toàn workspace, member chỉ xem task được giao/được nhắc. Đây là dữ liệu cho tab Đã xử lý.
- Gửi lại cùng mã dòng trong cùng lô với cùng owner và mã ngoài sẽ trả về task đã lưu. Server từ chối dùng lại mã dòng cho lô khác. Khi nhập lại từ tệp mới, nên có `external_id` ổn định để phát hiện trùng giữa các lô.
Đường dẫn request frontend tập trung trong `lib/core/network/api_paths.dart`; mã lỗi nằm trong `lib/core/error/failure_codes.dart`. Backend dùng `ApiRoute` và `ApiErrorCode`. Kiểm thử route contract bảo vệ 59 route trước/sau khi tách constants. Nhãn UI được quản lý riêng trong catalog, không thay thế wire value.
