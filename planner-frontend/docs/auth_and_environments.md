# Xác thực Google, Phiên làm việc & Cấu hình Môi trường

## 1. Google-only Authentication & Session State Machine

- **Web**: sử dụng `WebGoogleSignInGateway` (`FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider())`) trực tiếp từ thao tác bấm nút của người dùng (tránh bị trình duyệt chặn popup).
- **Android**: đi qua `GoogleSignInAndroidGateway` với `GOOGLE_WEB_CLIENT_ID` (OAuth 2.0 **Web Client ID**, không dùng Android Client ID hay Firebase API key) rồi đổi credential sang Firebase Auth.
- **Vòng đời phiên (`SessionPhase` trong `lib/app/di/session_provider.dart`)**:
  1. `initializing`: Đợi sự kiện đầu tiên từ stream Firebase Auth.
  2. `unauthenticated`: Chưa đăng nhập → `auth_redirect.dart` lưu đích đến nội bộ hợp lệ vào `PendingDestinationStore` và chuyển về `/login`.
  3. `bootstrapping`: Đã có Firebase user → gọi `POST /auth/bootstrap` kèm Bearer ID token để lấy Mongo `userId`, `email`, `displayName`, `role` và `status`.
  4. `active`: Phiên hợp lệ → mở `PlannerShell` và điều hướng về `PendingDestinationStore` (hoặc `/workspaces`).
  5. `suspended`: Backend trả `403 USER_SUSPENDED` → dọn sạch cache workspace/account và đưa tới `/suspended` (không lặp retry).
  6. `bootstrapError`: Lỗi mạng/503 tạm thời khi bootstrap → đưa tới `/session-error` có nút **Thử lại** mà không tự xóa phiên Google của người dùng.
- Tuyệt đối không lưu ID token, refresh token hoặc invitation token vào `SharedPreferences`.

## 2. Cấu hình Ứng dụng & Firebase Client

`AppConfig.load()` đọc từ `--dart-define` / `--dart-define-from-file` và tự động fallback sang `config/<APP_ENV>.json`:

| Khóa `--dart-define` / JSON | Bắt buộc | Mô tả |
|---|---|---|
| `APP_ENV` | Có | `development`, `staging` hoặc `production` |
| `API_BASE_URL` | Có | URL tuyệt đối kết thúc bằng `/api/v1` (bắt buộc `https://` ngoài `development`) |
| `DEMO_MODE` | Không | `true` / `false` (mặc định `false`) — mở chế độ xem trước dữ liệu mẫu Figma có gắn nhãn |
| `FIREBASE_API_KEY` | Khi chưa có `firebase_options.dart` | Public Web/Android API key của Firebase project |
| `FIREBASE_APP_ID` | Khi chưa có `firebase_options.dart` | Firebase App ID tương ứng môi trường |
| `FIREBASE_PROJECT_ID` | Khi chưa có `firebase_options.dart` | Khớp với `FIREBASE_PROJECT_ID` trên `planner-backend` |
| `FIREBASE_MESSAGING_SENDER_ID` | Khi chưa có `firebase_options.dart` | Sender ID công khai của Firebase project |
| `FIREBASE_AUTH_DOMAIN` | Khuyến nghị trên Web | Ví dụ `<project-id>.firebaseapp.com` |
| `FIREBASE_STORAGE_BUCKET` | Tuỳ chọn | Bucket mặc định của Firebase nếu có |
| `GOOGLE_WEB_CLIENT_ID` | Bắt buộc trên Android | OAuth 2.0 Web Client ID để lấy Google `idToken` trên Android |

Có thể chạy `flutterfire configure --platforms=web,android` trên cùng Firebase project với backend để sinh `lib/firebase_options.dart` và gắn vào `bootstrap.dart`.

> **Cảnh báo bảo mật**: Không bao giờ đưa `firebase-service-account.json`, `MONGODB_URI`, `REDIS_URL`, `GITHUB_PRIVATE_KEY` hoặc `R2_SECRET_ACCESS_KEY` vào `planner-frontend/`.
