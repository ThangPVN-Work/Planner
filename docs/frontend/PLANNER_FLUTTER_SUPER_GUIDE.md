# Planner Flutter Super Guide — Code dự án từ A–Z

Ngày lập: 02/12/2026 — Cập nhật đồng bộ theo code thực tế: 04/12/2026. Nền tảng ưu tiên **Flutter Web** (`Flutter 3.50.1` / `Dart ^3.14.0`); cùng codebase hỗ trợ **Android**. Ứng dụng `planner-frontend/` đã được cài đặt đầy đủ theo thiết kế [Planner – Figma](https://www.figma.com/design/1t68CVCwEiSqVOYIpgMzce/Planner?node-id=0-1) và vượt qua `dart format`, `flutter analyze`, `flutter test`, `flutter build web --release`. Khi chỉnh sửa code, luôn đọc kèm [planner-frontend/AGENTS.md](../../planner-frontend/AGENTS.md).

## 0. Cách dùng tài liệu và phạm vi

Đọc [Folder Structure & Architecture](PLANNER_FLUTTER_WEB_ARCHITECTURE.md) để xem cây thư mục và giải thích từng lớp. Tài liệu này hướng dẫn thứ tự code, contracts, nền tảng kỹ thuật, cách phát triển mở rộng từng feature, kiểm thử và release.

Nguồn nghiệp vụ: [Backend Super Guide](../backend/PLANNER_BACKEND_SUPER_GUIDE.md) mục 26–38; [database](../database/README.md); [requirements](../database/requirement-snapshot.md); [DisNoteDocument](../database/join-and-document-design.md). Mọi endpoint thực tế đã triển khai (38 endpoints) và đang chờ trên backend (2 endpoints: `GET /admin/users`, `POST .../topics/:topicId/move`) được đối chiếu trực tiếp tại [planner-frontend/docs/api_contract.md](../../planner-frontend/docs/api_contract.md).

### 0.1. Quyết định thống nhất

| Hạng mục | Chọn |
|---|---|
| Package/app | `planner_frontend`, thư mục `planner-frontend` |
| SDK & Material UI | Flutter `3.50.1` / Dart `^3.14.0`, `material_ui: ^1.11.1` (`package:material_ui/material_ui.dart` thay cho `package:flutter/material.dart`); cấm `dart:io` trong `lib/` |
| Architecture | Feature-first, MVVM, `presentation → domain ← data` (kiểm tra tự động bằng `architecture_boundary_test.dart`) |
| DI/state | Riverpod 3.x (`flutter_riverpod: ^3.0.0`), khai báo provider thủ công (`Notifier`, `FutureProvider.autoDispose.family`) |
| Router | `go_router: ^17.0.0`, URL path strategy (`usePathUrlStrategy()`) trên Web |
| HTTP | `dio: ^5.9.0`, `ApiClient` và `UploadClient` tách riêng |
| Auth | Firebase Auth Google-only (`firebase_core`, `firebase_auth`, `google_sign_in`), Firebase SDK giữ session + `POST /auth/bootstrap` |
| DTO & Models | Dart immutable classes, sealed `Result<T>` / `Evidence`, mapper tường minh và Dart 3.14 null-aware map elements (`'key': ?value`) |
| Document | `DisNoteDocumentValue` Pure Dart (`lib/shared/domain/models/disnote_document.dart`) giữ canonical JSON `schemaVersion = 1`, bảo toàn unknown blocks/props |
| Design System | Palette ấm từ Figma (`#FFEFD3`, `#6CB0AF`, `#F4A89B`, `#FFF2A8`, `#1E293B`), font `Lexend` local + 51 SVG vector (`flutter_svg: ^2.5.1`) |
| Demo Preview Mode | `DemoModeNotifier` + `demo_repositories.dart` tách biệt khỏi `RepositoryImpl` thật, luôn gắn banner `CHẾ ĐỘ DEMO MẪU` |
| Settings | `shared_preferences` chỉ cho preference không nhạy cảm (tự chặn mọi key chứa `token`/`secret`/`auth`) |
| Deploy | Static Web qua HTTPS (tương thích Wasm), Android app bundle; không Docker |

Riverpod/Dio versions ở đây là họ API dùng trong ví dụ, không bảo đảm tương thích mọi Flutter cũ. Không dùng StateNotifier/AutoDisposeNotifier từ tutorial Riverpod 2 để trộn với Notifier/Ref API Riverpod 3. Với SDK/package khác phiên bản, kiểm migration chính thức và lock dependencies sau khi solver thành công.

Không thêm chat/call/AI/push, đổi mật khẩu, Firestore, Mongo client hoặc GitHub private key vào frontend. Owner workspace và system admin là hai quyền khác nhau. Backend luôn quyết định quyền/transition cuối cùng.

### 0.2. Lộ trình và gate

| Phase | Nội dung | Gate |
|---|---|---|
| F00 | Toolchain, API inventory, Firebase apps | Doctor, pub solve, xác nhận API nào có thật |
| F01 | Bootstrap/config/theme/error/HTTP | Web start, config invalid fail rõ |
| F02 | Google login/session/router | Web login thật, bootstrap, deep link/logout/suspended |
| F03 | Workspace/team/invitations/profile | Tenant/owner UI + server-denied states |
| F04 | Topic/task/List/Kanban/filter | Pagination, multi-assignee, CAS, drag flow |
| F05 | Document/upload/assets | JSON round-trip + complete + image resolver |
| F06 | Progress/history/submission/review | Hai user, snapshot bất biến, stale review |
| F07 | GitHub integration/admin | Callback, authorization denied, tenant isolation |
| F08 | Android/platform adapters | Debug/release Google sign-in, touch navigation |
| F09 | Tests/accessibility/performance | Analyze/tests/build + đo có bằng chứng |
| F10 | Deploy/CI/rollback | Refresh URL, CORS, config và release smoke |

Không bỏ qua gate bằng mock. Mock giúp code/test trong khi API pending nhưng không chứng minh feature live hoạt động.

## 1. F00 — Kiểm tra môi trường và tạo project

PowerShell, từ `D:/code/Planner`:

```powershell
flutter --version
dart --version
flutter doctor -v
flutter devices
```

Cần Flutter stable có Dart 3, Chrome cho Web, Android SDK/JDK tương thích Flutter cho Android. Không chạy flutter upgrade nếu đang có project khác phụ thuộc SDK đó; ghi version trong README và dùng cùng SDK trong CI. `flutter doctor --android-licenses` chỉ chạy sau khi đọc license và đồng ý.

Nếu chưa có repo frontend:

```powershell
flutter create --project-name planner_frontend --platforms web,android planner-frontend
cd planner-frontend
flutter pub add flutter_riverpod:^3.0.0 dio:^5.0.0 go_router firebase_core firebase_auth google_sign_in shared_preferences json_annotation
flutter pub add --dev build_runner json_serializable
```

Đặt organization/applicationId chính thức trước khi cấu hình Firebase Android. Nếu folder đã có code thì không flutter create đè; đọc git diff trước. `flutter pub add` chọn bản giải được với SDK, commit pubspec.lock của app. Không sửa lock bằng tay hoặc ép dependency_overrides để giấu conflict.

Merge dev dependencies, không ghi đè block đã có:

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter
  flutter_driver:
    sdk: flutter
```

`flutter_driver` chỉ phục vụ web integration runner ở mục 24, không dùng làm API business. Giữ flutter_lints/build_runner/json_serializable đã có. Tạo thư mục theo PowerShell script ở mục 13 của architecture doc; chưa cần tạo hàng trăm file rỗng.

### 1.1. API inventory trước khi code

Trong `docs/api_contract.md`, mỗi endpoint ghi method/path, implemented/pending, operationId, request/response mẫu, error codes, auth/policy, version của spec đã đối chiếu. Ví dụ workspace list kỳ vọng `{items:[...],nextCursor:null}` nhưng phải kiểm bản API thật, không âm thầm support mọi shape bằng dynamic.

Minimal endpoints mở khóa app: POST `/auth/bootstrap`, GET `/users/me`, GET/POST `/workspaces`, task list/detail và các command. Nếu API chưa có thì hoàn thiện backend hoặc viết fake repo dành test; không tự invent response rồi báo tích hợp xong.

## 2. Firebase cho Web và Android

1. Firebase Console → tạo/chọn project development của Planner.
2. Authentication → Sign-in method → Google → Enable + support email → Save. Không bật Email/Password cho sản phẩm.
3. Project settings → General → thêm Web app và Android app. Android package name khớp applicationId.
4. Authentication → Settings → Authorized domains: thêm localhost khi dev và hostname Web production khi release.
5. Trong `android/`, chạy `./gradlew.bat signingReport`; thêm SHA-1 debug. Khi phát hành thêm release/Play App signing certificate fingerprint.
6. Cài Firebase CLI và FlutterFire, chạy trong project Flutter:

```powershell
npm install --global firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=web,android
```

Chọn cùng project với backend của môi trường đó. Tool tạo lib/firebase_options.dart. Android google-services.json và Gradle Google services phải được cấu hình theo FlutterFire/Google Sign-In; chạy lại configure khi đổi provider/platform, kiểm file mới có Web OAuth client entry. Nếu SDK Android đòi serverClientId thì dùng OAuth **Web Client ID**, không lấy Android Client ID hay Firebase apiKey.

Firebase client config không phải admin credential. Tuyệt đối không copy `firebase-service-account.json`, PRIVATE_KEY, Mongo/Redis URI hoặc R2 secret vào Flutter. FE không nhận refresh token để chuyển về backend. Dev/prod có Firebase project/options khác nhau, API_BASE_URL đổi không tự đổi Firebase.

## 3. F01 — Public config và bootstrap

### 3.1. config/development.json

```json
{
  "APP_ENV": "development",
  "API_BASE_URL": "http://localhost:3000/api/v1"
}
```

Mọi dart-define được compile vào client, không phải secret store. Dùng file example có thể commit; file theo môi trường chỉ chứa public values, quyết định ignore theo quy ước team. Không yêu cầu dotenv runtime giống NestJS.

### 3.2. `lib/core/config/app_config.dart` (tích hợp cả `--dart-define`, fallback `config/<env>.json` và `FirebasePublicConfig`)

Trong code thực tế (`lib/core/config/app_config.dart`), `AppConfig.load()` đọc ưu tiên từ `--dart-define` (`APP_ENV`, `API_BASE_URL`, `DEMO_MODE`), nếu thiếu thì fallback đọc từ asset `config/<APP_ENV>.json` (mặc định `config/development.json`), đồng thời cung cấp `FirebasePublicConfig.tryFromDefines` để khởi tạo Firebase client từ `--dart-define` khi chưa chạy `flutterfire configure`:

```dart
// Tóm lược logic thực tế trong lib/core/config/app_config.dart:
final config = await AppConfig.load(); // đọc --dart-define hoặc fallback config/<env>.json
final firebaseOptions = FirebasePublicConfig.tryFromDefines; // đọc FIREBASE_API_KEY, FIREBASE_APP_ID, ...
```

Các quy tắc kiểm tra bất biến trong `AppConfig.parse`:
- `APP_ENV` chỉ nhận `development`, `staging`, `production`.
- `API_BASE_URL` phải là URL HTTP(S) hợp lệ có host, không chứa credentials/query/fragment và kết thúc bằng `/api/v1` (hàm `normalizedBaseUrl` chuẩn hóa bỏ dấu `/` dư ở cuối).
- Khi `APP_ENV != development`, bắt buộc `https://`.
- Không hiển thị raw config/exception chứa thông tin nhạy cảm lên màn hình lỗi.

### 3.3. `lib/main.dart` (quy ước `package:material_ui/material_ui.dart` trên Flutter 3.50)

> **Quy tắc quan trọng trên SDK Flutter `3.50.1` / Dart `3.14.0`**: Mọi widget và theme Material trong toàn bộ project (`main.dart`, `app.dart`, `bootstrap.dart`, `shared/presentation`, `features/*/presentation`) đều import từ `package:material_ui/material_ui.dart` thay vì `package:flutter/material.dart`. Các đoạn snippet minh họa cũ bên dưới nếu ghi `package:flutter/material.dart` thì khi đưa vào `planner-frontend/` phải đổi sang `package:material_ui/material_ui.dart`.

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app/bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  await bootstrap();
}
```

Merge dependency SDK `flutter_web_plugins: {sdk: flutter}` vào dependencies trước khi import. API usePathUrlStrategy được thiết kế có thể gọi từ entry đa nền tảng. Web server phải fallback path về index.html, không dùng hash routing vì invitation token nằm trong fragment.

### 3.4. lib/app/bootstrap.dart — khung composition

```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config/app_config.dart';
import '../firebase_options.dart';
import 'app.dart';
import 'di/core_providers.dart';

Future<void> bootstrap() async {
  try {
    final config = AppConfig.fromDefines();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(ProviderScope(
      overrides: [appConfigProvider.overrideWithValue(config)],
      child: const PlannerApp(),
    ));
  } catch (_) {
    runApp(const MaterialApp(
      home: Scaffold(
        body: Center(child: Text('Không thể khởi tạo ứng dụng.')),
      ),
    ));
  }
}
```

Không log raw startup error lên console public. `PlannerApp` và core providers được bổ sung các mục sau; file này chưa chạy độc lập. Khi bootstrap lỗi trước login, hiển thị lỗi config/kết nối có hướng xử lý, không giả user đã logout. Error reporting bổ sung scrub data ở mục 23.

## 4. Core errors, Result và PageResult

### 4.1. lib/core/error/failure.dart

```dart
final class Failure {
  const Failure(this.code, this.message, {
    this.statusCode,
    this.correlationId,
    this.retryAfter,
  });
  final String code;
  final String message;
  final int? statusCode;
  final String? correlationId;
  final Duration? retryAfter;

  bool get isConflict => statusCode == 409;
}
```

### 4.2. lib/core/error/result.dart

```dart
import 'failure.dart';

sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failed<T> extends Result<T> {
  const Failed(this.failure);
  final Failure failure;
}
```

### 4.3. lib/shared/domain/models/page_result.dart

```dart
final class PageResult<T> {
  PageResult({required Iterable<T> items, required this.nextCursor})
      : items = List.unmodifiable(items);
  final List<T> items;
  final String? nextCursor;
}
```

Domain return Result và entity, không DioException/Response. Không bắt mọi lỗi lập trình rồi đổi thành “mất mạng”: catch transport/format failures tại data boundary, bug khác phải hiện trong dev/test với telemetry đã scrub ở production.

## 5. HTTP client và Firebase ID token

### 5.1. lib/core/auth/id_token_provider.dart

```dart
abstract interface class IdTokenProvider {
  Future<String?> getToken({bool forceRefresh = false});
}
```

### 5.2. lib/core/auth/firebase_id_token_provider.dart

```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'id_token_provider.dart';

final class FirebaseIdTokenProvider implements IdTokenProvider {
  FirebaseIdTokenProvider(this.auth);
  final FirebaseAuth auth;
  Future<String?>? _refreshing;

  @override
  Future<String?> getToken({bool forceRefresh = false}) async {
    final user = auth.currentUser;
    if (user == null) return null;
    if (!forceRefresh) return user.getIdToken();
    final pending = _refreshing;
    if (pending != null) return pending;
    final operation = user.getIdToken(true);
    _refreshing = operation;
    try {
      return await operation;
    } finally {
      if (identical(_refreshing, operation)) _refreshing = null;
    }
  }
}
```

Đây là single-flight refresh, không phải retry request. Khi account đổi phải dựng lại provider/token adapter hoặc bổ sung UID vào khóa pending; một refresh user cũ không được phát token sang request account mới. Session gate bên dưới hủy account-scoped queries khi UID đổi.

### 5.3. lib/core/network/auth_interceptor.dart

```dart
import 'package:dio/dio.dart';
import '../auth/id_token_provider.dart';

final class AuthInterceptor extends Interceptor {
  AuthInterceptor(this.tokens, this.apiRoot);
  final IdTokenProvider tokens;
  final Uri apiRoot;

  @override
  Future<void> onRequest(
    RequestOptions options, RequestInterceptorHandler handler,
  ) async {
    if (options.uri.origin != apiRoot.origin ||
        !options.uri.path.startsWith('${apiRoot.path}/')) {
      handler.reject(DioException(
        requestOptions: options,
        type: DioExceptionType.cancel,
        message: 'Backend origin/path mismatch',
      ));
      return;
    }
    if (options.extra['public'] == true) {
      handler.next(options);
      return;
    }
    try {
      final token = await tokens.getToken();
      if (token == null) {
        handler.reject(DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          message: 'Authentication required',
        ));
        return;
      }
      options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    } catch (_) {
      handler.reject(DioException(
        requestOptions: options,
        message: 'Could not obtain identity token',
      ));
    }
  }
}
```

Không log Authorization. Không tự fetch arbitrary URL bằng API client. Path source phía dưới dùng tương đối `workspaces` thay vì `/workspaces` để giữ `/api/v1/`. Redirect HTTP tắt để token không đi sang host khác. Command timeout có thể đã commit, interceptor không replay mù.

### 5.4. lib/core/network/api_client.dart

```dart
import 'package:dio/dio.dart';
import '../auth/id_token_provider.dart';
import '../config/app_config.dart';
import 'auth_interceptor.dart';

Dio createApiClient(AppConfig config, IdTokenProvider tokens) {
  final root = Uri.parse(config.apiBaseUrl);
  final dio = Dio(BaseOptions(
    baseUrl: '${config.apiBaseUrl}/',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 20),
    followRedirects: false,
    headers: {'Accept': 'application/json'},
  ));
  dio.interceptors.add(AuthInterceptor(tokens, root));
  return dio;
}
```

### 5.5. lib/core/network/api_error_mapper.dart

```dart
import 'package:dio/dio.dart';
import '../error/failure.dart';

Failure mapApiError(DioException error) {
  final response = error.response;
  final data = response?.data;
  final json = data is Map<String, dynamic> ? data : <String, dynamic>{};
  final rawCode = json['code'];
  return Failure(
    rawCode is String ? rawCode : 'NETWORK_OR_HTTP_ERROR',
    'Không thể hoàn tất yêu cầu. Vui lòng thử lại.',
    statusCode: response?.statusCode,
    correlationId: json['correlationId'] is String
        ? json['correlationId'] as String
        : null,
  );
}
```

Mapper không render error.message/raw response từ proxy. Mở rộng Retry-After cả dạng seconds/HTTP-date, details lỗi field theo schema whitelist và code cụ thể trước khi release; đừng tự hiển thị HTML từ response. 401 refresh token rồi retry GET tối đa một lần có marker, command giữ draft/refetch hoặc yêu cầu bấm lại sau khi xác nhận kết quả.

## 6. F02 — Google login và Planner session

### 6.1. lib/core/platform/google_sign_in_gateway.dart

```dart
abstract interface class GoogleSignInGateway {
  Future<void> signIn();
  Future<void> signOut();
}
```

### 6.2. lib/core/platform/google_sign_in_web.dart

```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'google_sign_in_gateway.dart';

final class WebGoogleSignInGateway implements GoogleSignInGateway {
  WebGoogleSignInGateway(this.auth);
  final FirebaseAuth auth;

  @override
  Future<void> signIn() async {
    await auth.signInWithPopup(GoogleAuthProvider());
  }

  @override
  Future<void> signOut() => auth.signOut();
}
```

Gọi signIn trực tiếp từ nút bấm để tránh browser chặn popup; bắt FirebaseAuthException ở login ViewModel, map popup-closed-by-user thành cancel, account/provider errors thành thông báo phù hợp. Không coi user cancel là tài khoản bị khóa. Android adapter triển khai mục 22.

### 6.3. lib/features/auth/domain/entities/planner_session.dart

```dart
final class PlannerSession {
  PlannerSession({
    required this.id,
    required this.firebaseUid,
    required this.displayName,
    required this.role,
    required this.status,
    required Iterable<String> memberOf,
    required Iterable<String> ownerOf,
  }) : memberOf = Set.unmodifiable(memberOf),
       ownerOf = Set.unmodifiable(ownerOf);

  final String id;
  final String firebaseUid;
  final String displayName;
  final String role;
  final String status;
  final Set<String> memberOf;
  final Set<String> ownerOf;

  bool get active => status == 'active';
  bool owns(String workspaceId) => ownerOf.contains(workspaceId);
}
```

Không lấy Firebase UID làm assignee/creator. Backend DTO profile cần thống nhất tên membership: data source map workspace_member/workspace_owner sang entity memberOf/ownerOf; không để UI phụ thuộc field Mongo.

### 6.4. Session implementation recipe

Tạo theo thứ tự:

| File | Nội dung phải triển khai |
|---|---|
| domain/repositories/auth_repository.dart | `bootstrap()`, `currentProfile()`, `revokeSessions()` trả Result<PlannerSession>/Result<void> |
| data/dtos/planner_user_dto.dart | Parse id/firebaseUid/name/role/status/memberships; reject thiếu/sai field, không fallback admin/active |
| data/data_sources/planner_session_data_source.dart | POST auth/bootstrap không nhận identity body, GET users/me |
| data/repositories/auth_repository_impl.dart | Map DTO/entity, transport errors; không ghi lại role/status từ Firebase name/email |
| presentation/providers/auth_dependencies.dart | Provider<AuthRepository> yêu cầu app composition override bằng implementation |
| presentation/view_models/login_view_model.dart | Command busy/cancel/error, gọi GoogleSignInGateway; không giữ raw UserCredential trong state UI |
| app/di/session_provider.dart | Theo Firebase UID stream + bootstrap state; clear scope khi account đổi/logout |

Session state machine:

```mermaid
stateDiagram-v2
  [*] --> Initializing
  Initializing --> SignedOut: SDK trả null
  Initializing --> Bootstrapping: Có Firebase user
  SignedOut --> Bootstrapping: Google login thành công
  Bootstrapping --> Active: Backend xác nhận
  Bootstrapping --> Suspended: Backend trả USER_SUSPENDED
  Bootstrapping --> RecoverableError: Mạng hoặc API pending
  RecoverableError --> Bootstrapping: User retry
  Active --> SignedOut: Logout
  Active --> Bootstrapping: Đổi account
```

Không chỉ kiểm auth.currentUser != null để cho vào app. `verifyIdToken` backend hiện tại không đủ chứng minh đã có Mongo profile/policy Google-only; endpoint bootstrap phải được implement theo contract. 403 suspended là terminal state cho phiên UI, không refresh loop. Email/displayName từ client không là bằng chứng authorization.

Auth stream chỉ điều phối khi UID đổi; token refresh event cùng UID không được bootstrap lặp vô hạn. Không gọi bootstrap từ widget build hoặc router redirect. Tách auth identity provider app scope với resource providers account scope. Revoke sessions cần recent Google reauthentication và API policy đã có, không bật nút khi backend chưa implement.

## 7. Riverpod composition không làm bẩn domain

### 7.1. lib/app/di/core_providers.dart

```dart
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/auth/id_token_provider.dart';
import '../../core/auth/firebase_id_token_provider.dart';
import '../../core/network/api_client.dart';

final appConfigProvider = Provider<AppConfig>((ref) {
  throw StateError('AppConfig must be supplied by bootstrap');
});
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});
final idTokenProvider = Provider<IdTokenProvider>((ref) {
  return FirebaseIdTokenProvider(ref.watch(firebaseAuthProvider));
});
final apiClientProvider = Provider<Dio>((ref) {
  final client = createApiClient(
    ref.watch(appConfigProvider), ref.watch(idTokenProvider),
  );
  ref.onDispose(() => client.close(force: true));
  return client;
});
```

`apiClientProvider` không watch bootstrap session để tránh vòng auth repo → API → session → auth repo. Account-scope root phải override resource providers hoặc dùng keys theo account, không hủy singleton Firebase SDK khi route dispose.

Feature khai báo dependency provider cạnh presentation, domain giữ interface thuần. App composition import implementation và override dependency provider; không buộc ViewModel import app/di chứa mọi feature, tránh vòng dependency. Với snippet core providers này, app/di có thể dùng rộng bởi data composition; feature ViewModel chỉ đọc dependency contract provider riêng.

Mỗi action state độc lập; không có một isLoading toàn app. Riverpod build/recompute dùng cho query hoặc đọc resource; command POST chỉ chạy trong method có user intent. Disable automatic retry cho provider có bootstrap side effect bằng `retry: (count,error) => null` hoặc đặt bootstrap command explicit. Không dùng provider auto-retry như cơ chế bảo đảm transaction.

## 8. Router, theme và shell

### 8.1. lib/app/app.dart

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'router/app_router.dart';

class PlannerApp extends ConsumerWidget {
  const PlannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Planner',
      theme: ThemeData(useMaterial3: true),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
```

### 8.2. Router implementation recipe

Tạo `app_routes.dart` constants; `app_router.dart` chứa GoRouter Provider; `auth_redirect.dart` pure decision dựa session + Uri, có unit test. Dùng ChangeNotifier bridge/listenable để refresh redirect khi session thay đổi, giữ một GoRouter instance ổn định trong app scope; dispose router/bridge khi provider dispose. Không rebuild toàn router mỗi token refresh rồi mất stack.

ShellRoute/StatefulShellRoute chứa navigation và workspace layout. Đăng ký `/login`, `/workspaces`, `/profile`, workspace board/detail/members/settings, `/invitations/accept`, `/integrations/github/callback`, `/admin/users`; xem bảng URL đầy đủ architecture doc. Khai route task `new` trước `:taskId`. ErrorBuilder không lộ exception hoặc raw URI fragment.

Redirect rules: initializing/bootstrap pending → auth gate giữ pending path; signed out → login; active → pending destination đã allowlist hoặc workspaces; suspended → màn hình suspended. Recoverable error hiển thị retry, không signOut user. Check owner/admin trên route giúp UX, không thay API auth.

Pending destination chỉ đường nội bộ, reject `//external`, scheme/host, không nhận `redirect=https://...` tự do. Invitation fragment capture vào memory, scrub address bar trước chuyển login; popup sign-in giữ memory. Nếu full reload mất token thì yêu cầu mở lại link, không lưu raw invite token vào preferences. Browser refresh phải lấy task từ IDs URL, không phụ thuộc extra object.

Theme chia app_colors/typography/spacing, dùng ThemeExtension hoặc theme API thống nhất. Breakpoints đề xuất compact<768, medium<1200, expanded>=1200 logical pixels; dùng LayoutBuilder constraints. Shell desktop sidebar, tablet navigation rail, compact drawer; task detail compact full screen. Không copy business ViewModel cho từng responsive layout.

## 9. F03 — Luồng mẫu đầy đủ: workspace list

Slice này minh họa code đọc dữ liệu thật, không mock UI. Các import từ package:planner_frontend khớp tên package ở F00. API GET workspaces phải tồn tại và khớp response trước khi chạy. Route chỉ mount slice sau session active, không gọi trước bootstrap.

### 9.1. lib/features/workspaces/domain/entities/workspace.dart

```dart
final class Workspace {
  const Workspace({
    required this.id,
    required this.name,
    required this.taskPrefix,
    required this.version,
  });
  final String id;
  final String name;
  final String taskPrefix;
  final int version;
}
```

### 9.2. lib/features/workspaces/domain/repositories/workspace_repository.dart

```dart
import 'package:planner_frontend/core/error/result.dart';
import 'package:planner_frontend/shared/domain/models/page_result.dart';
import '../entities/workspace.dart';

abstract interface class WorkspaceRepository {
  Future<Result<PageResult<Workspace>>> list({String? cursor});
}
```

Mở rộng create/join/rotate/leave/transfer bằng domain commands khi tới mục 11; không thêm phương thức stub trả dữ liệu giả chỉ để hoàn thành interface.

### 9.3. lib/features/workspaces/data/dtos/workspace_dto.dart

```dart
import '../../domain/entities/workspace.dart';

final class WorkspaceDto {
  const WorkspaceDto(this.id, this.name, this.taskPrefix, this.version);
  final String id;
  final String name;
  final String taskPrefix;
  final int version;

  factory WorkspaceDto.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final prefix = json['taskPrefix'];
    final version = json['version'];
    if (id is! String ||
        !RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(id) ||
        name is! String || name.trim().isEmpty ||
        prefix is! String || version is! int || version < 0) {
      throw const FormatException('Invalid workspace response');
    }
    return WorkspaceDto(id, name, prefix, version);
  }

  Workspace toEntity() => Workspace(
    id: id, name: name, taskPrefix: taskPrefix, version: version,
  );
}
```

### 9.4. lib/features/workspaces/data/data_sources/workspace_remote_data_source.dart

```dart
import 'package:dio/dio.dart';
import 'package:planner_frontend/shared/domain/models/page_result.dart';
import '../dtos/workspace_dto.dart';

final class WorkspaceRemoteDataSource {
  WorkspaceRemoteDataSource(this.api);
  final Dio api;

  Future<PageResult<WorkspaceDto>> list({String? cursor}) async {
    final response = await api.get<Object?>('workspaces', queryParameters: {
      'limit': 20,
      if (cursor != null) 'cursor': cursor,
    });
    final body = response.data;
    if (body is! Map<String, dynamic> || body['items'] is! List) {
      throw const FormatException('Invalid workspace page');
    }
    final next = body['nextCursor'];
    if (next != null && (next is! String || next.isEmpty)) {
      throw const FormatException('Invalid nextCursor');
    }
    final items = <WorkspaceDto>[];
    for (final item in body['items'] as List) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid workspace item');
      }
      items.add(WorkspaceDto.fromJson(item));
    }
    return PageResult(items: items, nextCursor: next as String?);
  }
}
```

Nếu actual backend trả `_id` thay `id` thì sửa serializer backend hoặc chốt mapping DTO có test; không sửa domain/widgets thành dynamic. PageResult là container thuần dùng chung, không chứa HTTP headers; serverNow có thể thêm field vào PageResult khi contract board cần.

### 9.5. lib/features/workspaces/data/repositories/workspace_repository_impl.dart

```dart
import 'package:dio/dio.dart';
import 'package:planner_frontend/core/error/failure.dart';
import 'package:planner_frontend/core/error/result.dart';
import 'package:planner_frontend/core/network/api_error_mapper.dart';
import 'package:planner_frontend/shared/domain/models/page_result.dart';
import '../../domain/entities/workspace.dart';
import '../../domain/repositories/workspace_repository.dart';
import '../data_sources/workspace_remote_data_source.dart';

final class WorkspaceRepositoryImpl implements WorkspaceRepository {
  WorkspaceRepositoryImpl(this.remote);
  final WorkspaceRemoteDataSource remote;

  @override
  Future<Result<PageResult<Workspace>>> list({String? cursor}) async {
    try {
      final page = await remote.list(cursor: cursor);
      return Success(PageResult(
        items: page.items.map((item) => item.toEntity()),
        nextCursor: page.nextCursor,
      ));
    } on DioException catch (error) {
      return Failed(mapApiError(error));
    } on FormatException {
      return const Failed(Failure(
        'CONTRACT_MISMATCH', 'Dữ liệu trả về không tương thích.',
      ));
    }
  }
}
```

### 9.6. lib/features/workspaces/presentation/providers/workspace_dependencies.dart

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/workspace_repository.dart';

final workspaceRepositoryProvider = Provider<WorkspaceRepository>((ref) {
  throw StateError('WorkspaceRepository must be provided by composition');
});
```

App bootstrap bổ sung override sau appConfig override:

```dart
workspaceRepositoryProvider.overrideWith((ref) {
  final remote = WorkspaceRemoteDataSource(ref.watch(apiClientProvider));
  return WorkspaceRepositoryImpl(remote);
})
```

Đoạn trên là **expression trong overrides list**, không phải file riêng. Import dependency provider/data source/implementation/core providers vào bootstrap hoặc helper app/di/repository_providers.dart. ViewModel không import implementation.

### 9.7. lib/features/workspaces/presentation/states/workspace_list_state.dart

```dart
import 'package:planner_frontend/core/error/failure.dart';
import '../../domain/entities/workspace.dart';

final class WorkspaceListState {
  WorkspaceListState({
    Iterable<Workspace> items = const [],
    this.nextCursor,
    this.busy = false,
    this.loaded = false,
    this.failure,
  }) : items = List.unmodifiable(items);
  final List<Workspace> items;
  final String? nextCursor;
  final bool busy;
  final bool loaded;
  final Failure? failure;
}
```

### 9.8. lib/features/workspaces/presentation/view_models/workspace_list_view_model.dart

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:planner_frontend/core/error/result.dart';
import '../../domain/entities/workspace.dart';
import '../providers/workspace_dependencies.dart';
import '../states/workspace_list_state.dart';

final workspaceListProvider =
    NotifierProvider<WorkspaceListViewModel, WorkspaceListState>(
  WorkspaceListViewModel.new,
  isAutoDispose: true,
);

class WorkspaceListViewModel extends Notifier<WorkspaceListState> {
  int _generation = 0;

  @override
  WorkspaceListState build() {
    ref.onDispose(() => _generation++);
    return WorkspaceListState();
  }

  Future<void> load({bool nextPage = false}) async {
    final previous = state;
    if (previous.busy || (nextPage && previous.nextCursor == null)) return;
    final generation = ++_generation;
    state = WorkspaceListState(
      items: previous.items,
      nextCursor: previous.nextCursor,
      loaded: previous.loaded,
      busy: true,
    );
    final result = await ref.read(workspaceRepositoryProvider).list(
      cursor: nextPage ? previous.nextCursor : null,
    );
    if (!ref.mounted || generation != _generation) return;
    switch (result) {
      case Success(value: final page):
        final unique = <String, Workspace>{
          if (nextPage) for (final item in previous.items) item.id: item,
          for (final item in page.items) item.id: item,
        };
        state = WorkspaceListState(
          items: unique.values, nextCursor: page.nextCursor, loaded: true,
        );
      case Failed(failure: final failure):
        state = WorkspaceListState(
          items: previous.items,
          nextCursor: previous.nextCursor,
          loaded: previous.loaded,
          failure: failure,
        );
    }
  }
}
```

Đây là list không search, dùng busy để serialize load. Với board có query thay đổi, nâng cấp thành family key theo account/workspace/filter và generation + cancel ở mục 13; không copy busy rule này để chặn mọi đổi search. Auto-dispose chỉ dọn khi không có listeners: logout vẫn phải invalidate hoặc thay account-scoped ProviderScope để dữ liệu cũ không hiện cho account mới. Không sử dụng `ref.onDispose` để mutate provider khác.

### 9.9. lib/features/workspaces/presentation/views/workspace_list_view.dart

```dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../view_models/workspace_list_view_model.dart';

class WorkspaceListView extends ConsumerStatefulWidget {
  const WorkspaceListView({super.key});

  @override
  ConsumerState<WorkspaceListView> createState() => _WorkspaceListViewState();
}

class _WorkspaceListViewState extends ConsumerState<WorkspaceListView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = ref.read(workspaceListProvider);
      if (!state.loaded && !state.busy) {
        unawaited(ref.read(workspaceListProvider.notifier).load());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workspaceListProvider);
    final vm = ref.read(workspaceListProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Workspaces')),
      body: Column(children: [
        if (state.busy) const LinearProgressIndicator(),
        if (state.failure != null)
          ListTile(
            title: Text(state.failure!.message),
            trailing: TextButton(
              onPressed: state.busy ? null : () => vm.load(),
              child: const Text('Thử lại'),
            ),
          ),
        if (state.loaded && state.items.isEmpty)
          const Text('Bạn chưa tham gia workspace nào.'),
        Expanded(child: ListView.builder(
          itemCount: state.items.length,
          itemBuilder: (context, index) {
            final workspace = state.items[index];
            return ListTile(
              title: Text(workspace.name),
              subtitle: Text(workspace.taskPrefix),
              onTap: () => context.go('/workspaces/${workspace.id}/tasks'),
            );
          },
        )),
        if (state.nextCursor != null)
          TextButton(
            onPressed: state.busy ? null : () => vm.load(nextPage: true),
            child: const Text('Tải thêm'),
          ),
      ]),
    );
  }
}
```

Sau khi có slice: register view vào authenticated route, override repo, login thật, kiểm network chỉ request workspaces một lần khi mount, loading/empty/error/page states. Code chưa có create/join UI; đó là bước kế tiếp, không gọi list view này là workspace feature hoàn tất.

## 10. Profile và session synchronization

`features/profile`: UserProfile entity, ProfileRepository, remote GET/PATCH users/me, profile view/form ViewModel. Field sửa chỉ displayName, validate 1–100 sau trim theo backend. Submit busy riêng, giữ tên cũ khi API fail, không optimistic đổi tên toàn app trước server response nếu chưa có rollback.

Sau PATCH thành công: cập nhật session projection thông qua app-coordinated invalidate/current-profile refresh, không giữ hai current user mutable. Firebase displayName không tự là nguồn tên Planner mỗi login. Không render avatar hoặc thông tin chưa có trong schema. Không có đổi/reset mật khẩu/email/password register.

## 11. Workspace CRUD, membership và invitation

| Flow | Code cần viết | UX/error cần xử lý |
|---|---|---|
| Create | CreateWorkspaceCommand(name,taskPrefix), POST workspaces, map Workspace | Prefix uppercase theo regex backend, 409 prefix trùng, invalidate list sau commit |
| Edit | PATCH workspace name + expectedVersion | Không cho đổi prefix/counter, 409 refetch trước edit lại |
| Team | Cursor list users, UserSummary DTO | Không lộ membership workspace khác; pagination, search bounded |
| Join code | POST workspaces/join {code} | Trim/uppercase; rate limit; không log raw code; rejoin trả current workspace |
| Rotate/revoke | Owner settings actions + expectedVersion | Nêu rõ mã cũ ngừng dùng, không kick member đã tham gia |
| Invite | POST invitations email/expiresAt | Copy token/link một lần; không tuyên bố gửi email nếu backend chỉ tạo link |
| Accept | POST workspace-invitations/accept {token} | Google email mismatch/expired/revoked; scrub fragment, không replay tùy tiện |
| Leave/remove | Leave hoặc remove API | Owner cần transfer; task in_review có thể chặn; không xóa team row trước commit |
| Transfer | Target active member + workspace expectedVersion | Confirm tên member, old owner vẫn member; invalidate settings/team/session |

Mỗi flow có DTO request/response riêng, không gửi cả Workspace entity như patch body. Domain commands gồm input do user chọn, không chứa actorId/role từ client để backend tin dùng. Server-provided capability chỉ giúp UI; 403/404 luôn có màn hình xử lý dù action được bật.

Form controllers/focus nodes thuộc View, dispose trong View. Domain/ViewModel không nhận BuildContext/TextEditingController. Validation field local giúp UX nhưng backend là validation authoritative. Confirm dialog không giữ closures chứa token sau khi rời route.

## 12. F04 — Task models và CRUD

PlannerTask gồm id, workspaceId, topicId?, key, title, DisNoteDocument JSON value, creatorId, assignee[], mentions[], status, progress, dueAt, position transport string, version, currentUpdateId?, createdAt/updatedAt. Collections BSON không serialize thẳng sang widget; map server Date ISO thành DateTime UTC và IDs thành String.

### 12.1. lib/features/tasks/domain/entities/task_status.dart

```dart
enum TaskStatus {
  todo('todo'),
  inProgress('in_progress'),
  inReview('in_review'),
  done('done');

  const TaskStatus(this.wireValue);
  final String wireValue;

  static TaskStatus parse(String value) => TaskStatus.values.firstWhere(
    (item) => item.wireValue == value,
    orElse: () => throw const FormatException('Unsupported task status'),
  );
}
```

TaskDto.fromJson parse enum bằng hàm này; unknown status là contract mismatch, không tự fallback todo. progress 0–100, dueAt ISO có timezone. Description là object không jsonEncode thêm lần nữa. Có thể dùng json_serializable cho field thông thường, nhưng có converter test cho enum/date/document không mất props.

### 12.2. Codegen DTO khi cần

Khi thêm `@JsonSerializable`, có `part 'task_dto.g.dart'`; import annotations; chạy:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

Chỉ chạy trong frontend, git diff kiểm generated files. Flag này xử lý output codegen, không phải lệnh dọn source tự viết. Không dùng build_runner/Riverpod generator nếu mẫu ViewModel đang viết manual và chưa chuyển toàn feature. Commit generated DTO theo quy ước repo; CI không được dựa vào file máy cá nhân chưa commit.

### 12.3. CRUD/assignment commands

| Command | API | Ghi chú |
|---|---|---|
| CreateTask | POST workspaces/:wid/tasks | Title/document/dueAt/assignee[], topicId optional; server cấp key/status/version |
| EditTask | PATCH .../tasks/:tid | Whitelist title/description/dueAt + expectedVersion |
| AssignTask | PUT .../tasks/:tid/assignees | assignee array gồm Mongo user IDs, không firebaseUid |
| MoveTask | POST .../tasks/:tid/move | Neighbor IDs/topic/standalone/expectedVersion; server tính position |
| FindTaskByKey | GET .../tasks/by-key/:key | Scope workspace; debounce; không quét tất cả client-side |

Task form hỗ trợ zero/multi-assignee, standalone/topic, due date/time theo timezone hiển thị rồi convert UTC. Chưa có taskId thì document chưa thể upload ảnh: lưu task trước, sau đó mở editor upload. API baseline không có DELETE task, không hiện delete/archive nút giả. In_review/done content/assignment lock theo policy; owner reopen trước sửa.

## 13. Board/List, filter và query state

`TaskBoardQuery` immutable có equality/hashCode đầy đủ: accountId, workspaceId, topic/standalone, statuses, creator, assignee mode any/all, mentions, progress range, created/due ranges, overdue, q, sort. Canonicalize set/list order để cache keys ổn định. Query string encode qua Uri queryParameters, không ghép raw text vào URL.

Provider family key gồm scope và query; autoDispose. Data layer sử dụng CancelToken cho GET; query generation cũ dù trả sau không được apply. Filter mới reset cursor/items, pagination append dedupe theo id và giữ order server. nextCursor opaque, không tự sửa cursor. Với board paginate per group/cột phải thống nhất contract API; không dùng một cursor cho nhiều dataset khác filters.

List và Kanban chỉ hai View của cùng state. View preference lưu local theo account/workspace; URL filter là source cho shareable query. Refresh/retry giữ draft riêng, không destroy form khi query page refresh. Mất membership 404/403 dọn scoped cached data và đóng editor; không giữ task cũ trên màn hình account mới.

### 13.1. Debounce recipe

ViewModel nhận setQuery(query), tăng generation, hủy Timer cũ/CancelToken cũ, schedule 300ms, load query hiện tại. Trước khi commit state kiểm ref.mounted + generation + scope key. ref.onDispose hủy timer/request, không invalidate provider khác. Test hai futures hoàn tất ngược thứ tự phải giữ kết quả query mới.

### 13.2. Deadline

```dart
import '../entities/task_status.dart';

bool isTaskOverdue({
  required DateTime dueAt,
  required DateTime serverNow,
  required TaskStatus status,
}) {
  return dueAt.isBefore(serverNow) &&
      (status == TaskStatus.todo || status == TaskStatus.inProgress);
}
```

Hàm đặt `features/tasks/domain/policies/task_deadline.dart`, import ../entities/task_status.dart khi tạo file thật. Dùng serverNow hoặc Clock đã hiệu chỉnh offset từ server; timer chỉ cập nhật hiển thị, quyền deadline vẫn server. In_progress 100% vẫn overdue, in_review 100% không đồng nghĩa done.

## 14. Topics và kéo thả

Topic feature có entity/repo/query, create/edit/reorder form, topic header. Không có topic version trong baseline: dùng expectedWorkspaceVersion cho command topic, không invent expectedTopicVersion. Reorder topic không tự đổi tasks sang workspace khác.

Drag preview không là committed state. Khi drop task: validate target nhóm/topic, tạo MoveTaskCommand với beforeId/afterId/standalone; send expectedVersion cũ; success dùng task server hoặc refetch board; 409 rollback preview và hiển thị task đã đổi. Không dùng double tính Decimal128 hoặc gửi position client đoán.

Drop qua cột STATUS khác phải mở đúng command dialog: todo→start summary, in_progress→submission evidence, in_review→review hoặc owner reopen, done→owner reopen. Không chuyển trạng thái qua generic PATCH status. Có action menu và keyboard thay drag cho accessibility/mobile. Rebalance nhiều task do backend xử lý, UI refetch đúng nhóm sau thay đổi.

## 15. F05 — DisNoteDocument integration

Trong `planner-frontend/`, hợp đồng tài liệu được hiện thực hoá tại `lib/shared/domain/models/disnote_document.dart` dưới dạng Pure Dart value object `DisNoteDocumentValue` (`format: "disnote-document"`, `schemaVersion: 1`, `id`, `blocks`, `metadata`) để dùng chung xuyên suốt `tasks`, `task_updates` và `task_reviews` (`SubmissionSnapshot`) mà không kéo bất kỳ dependency Flutter UI nào vào tầng `domain/`:

1. Giữ nguyên JSON object chuẩn (`toJson()` trả deep-copy map `format: "disnote-document"`, `schemaVersion: 1`), tuyệt đối không stringify hai lần hay chuyển sang Markdown/HTML.
2. Khi người dùng chỉnh sửa văn bản trên UI (`DisNoteDocumentValue.copyWithUpdatedContent`), toàn bộ các block mở rộng chưa biết hoặc custom props đều được bảo toàn nguyên vẹn khi round-trip (được kiểm chứng tự động trong `test/core/config_and_document_test.dart`).
3. Khi team tích hợp thêm widget rich-editor chuyên dụng của DisNote SDK ở tầng `presentation/`, chỉ bọc adapter tại widget (`task_description_reader.dart` / editor) và giữ nguyên `DisNoteDocumentValue` ở `domain/`.

`TaskDocumentValue` domain giữ canonical JSON immutable/deep-copy; adapter data boundary validate bằng SDK. Nếu SDK import Flutter, không đưa class SDK vào domain: giữ adapter trong presentation/data để entity Dart thuần. Không nhận arbitrary JSON không kiểm rồi gọi là document đã validate.

Editor/Reader widgets nhận value + onChanged và assetResolver. Validate byte size/depth/block count bằng policy backend, reject schema tương lai; không strip props/unknown blocks hợp lệ để dễ render. IDs document/block string không ép thành Mongo ObjectId. Metadata timestamps của document là ISO string, task timestamps parse DateTime riêng.

Mentions: picker active workspace members, inline entityId là Mongo user ID, label chỉ hiển thị. Server trích mentions từ JSON; không gửi mảng mentions thứ hai mâu thuẫn. Image block chỉ props.assetId; không attachments[] task, không lưu signed URL/HTML/Markdown thay JSON. Snapshot reader dùng snapshot.description, không task current description.

Draft dirty detection dùng document revision/deep equality hoặc serialized canonical hash theo policy, không object identity. Debounce draft UI nhưng explicit Save có expectedVersion; không auto-save mọi keystroke vào API khi chưa thiết kế coalescing/conflict. 409 giữ draft và committed copy để so sánh; không âm thầm overwrite.

## 16. R2 assets — upload hoàn chỉnh

Asset feature gồm UploadIntent/TaskAsset domain, AssetRepository, UploadTaskAsset use case, metadata API source và R2 upload source. File picker chọn ảnh đọc bytes dạng Uint8List trên Web; không dùng dart:io File/path trong code dùng chung. Adapter thực có thể dùng file_selector/file_picker sau review package, không tự coi filename là local path hợp lệ.

### 16.1. lib/features/assets/data/data_sources/r2_upload_data_source.dart

```dart
import 'dart:typed_data';
import 'package:dio/dio.dart';

final class R2UploadDataSource {
  R2UploadDataSource(this.uploadClient);
  final Dio uploadClient;

  Future<void> put({
    required Uri signedUrl,
    required Uint8List bytes,
    required Map<String, String> signedHeaders,
    required CancelToken cancelToken,
    required ProgressCallback onProgress,
  }) async {
    if (signedUrl.scheme != 'https') {
      throw const FormatException('Upload URL must use HTTPS');
    }
    await uploadClient.putUri<void>(
      signedUrl,
      data: bytes,
      options: Options(
        headers: signedHeaders,
        contentType: signedHeaders['Content-Type'],
        followRedirects: false,
      ),
      cancelToken: cancelToken,
      onSendProgress: onProgress,
    );
  }
}
```

uploadClient là Dio instance KHÔNG AuthInterceptor/LogInterceptor. Chỉ nhận URL/headers từ backend đã auth; allowlist host R2/bucket endpoint cấu hình, HTTPS và không nhận upload URL tùy ý từ form. Không tự thêm Authorization hoặc browser-forbidden Content-Length. Signed Content-Type phải khớp backend; browser CORS riêng R2, không sửa API CORS rồi kỳ vọng upload hết lỗi.

### 16.2. Upload use case từng bước

| Bước | State/UI | Failure behavior |
|---|---|---|
| Chọn file | selected, preview local | Validate MIME/size UX; server vẫn kiểm bytes |
| POST assets/upload-intents | requestingIntent | Lưu intent/token in-memory, bind task/actor |
| PUT R2 | uploading(progress) | Cancel/timeout giữ task document chưa có asset ref |
| POST assets/complete | finalizing | Chưa gọi thành công dù PUT đạt 100%; retry có policy intent |
| Nhận TaskAsset | ready | Chèn image block bằng assetId, không signed PUT URL |
| PATCH description | savingDocument | expectedVersion; 409 giữ asset đã ready + draft để retry có chủ đích |

Không tự xóa object khi description bỏ ảnh: history/snapshot có thể còn tham chiếu. Cancel không có nghĩa R2 đã xóa staging, backend sweep theo policy. Bản nộp review không được nhận asset chưa finalized. Download resolver xin URL theo taskId/assetId, cache ngắn trong memory scoped account, hết hạn refetch một lần; 403/404 không retry mãi.

## 17. F06 — Progress, timeline và submission

### 17.1. Progress/history

StartDialog nhận summary không rỗng + expectedVersion; ProgressDialog có summary, progress int 0..100, evidence optional. Chỉ assignee active theo committed task mới bật; backend vẫn kiểm user bị remove ngay trước command. Success nhận task version mới, invalidate/refetch timeline/board/detail theo scope.

Timeline dùng taskVersion cursor, không createdAt một mình. Render update_type khác task status: created/started/progress/submission/review_commented/approved/changes_requested/edited/moved/assigned/reopened. Actor là task_updater, không phải tasks.creator. Không có sửa/xóa history. Profile user đã rời team vẫn hiển thị audit projection server cho phép, không query user tùy ý vượt scope.

### 17.2. Submission

SubmissionViewModel giữ summary, selected finalized evidence, expectedVersion, command busy/error. Validate ít nhất một evidence; types image/link/pull_request có DTO union rõ, không mọi field optional trong một object. Link thường không bắt GitHub; PR mới có github.repositoryId/number. Nộp thành công đưa in_review/100, không done.

Evidence domain có thể dùng Dart sealed classes: ImageEvidence(assetId), LinkEvidence(Uri), PullRequestEvidence(Uri,repositoryId,number). Data mapper chỉ xuất field đúng biến thể; không gắn github vào image/link. Validate HTTPS, number>0; backend xác minh repo/URL/access, client không tự approve vì link tồn tại.

## 18. Review theo snapshot và reopen

Review route có taskId/updateId, tải submission snapshot cụ thể. Màn hình hiển thị title/description/assignee/mentions/evidence tại lúc nộp. Không dùng task detail hiện tại thay snapshot. Một review comment không phải approval.

| Action | Request | UX/permission |
|---|---|---|
| Comment update | updateId, verdict=comment, comment, expectedVersion | Member active, không thay status |
| Approve current | updateId, verdict=approved, comment, expectedVersion | Không thuộc snapshot.assignee, task in_review |
| Request changes | updateId, verdict=changes_requested, comment, progress 0..99, expectedVersion | Lý do bắt buộc; về in_progress |
| Reopen | summary, progress 0..99, expectedVersion | Owner; done/in_review theo backend policy |

Sau comment version task có thể tăng dù submission không đổi: approval lấy version task mới nhất, không dùng taskVersion submission để CAS. Stale submission 409 phải tải lại task/snapshot và cho user xem bản mới. Hai reviewer cùng approve: một thành công, người kia hiển thị đã được quyết định, không báo server lỗi chung. Không sửa review record cũ.

Capabilities tính cho UX dựa identity + task + snapshot; đừng ẩn toàn review page chỉ vì không có quyền approve, member vẫn có quyền đọc/comment theo policy. Task status/progress từ server sau command; không optimistic done trước commit.

## 19. F07 — GitHub repository integration

Owner settings: GET connected repo; POST installation-link → external navigation gateway; GitHub redirect về frontend callback; capture installationId/state, scrub query nếu chứa nonce, chờ Google active rồi GET github/setup với Bearer. Browser redirect không mang Firebase header tự động.

Không tự coi state hoặc installationId chứng minh quyền installation. Backend có thể yêu cầu authorization proof hoặc trả denied/pending; UI giữ connection chưa xác nhận, không cho chọn repository trước success. Nếu backend chưa có proof flow thì endpoint phụ thuộc pending, không bypass.

Repo chooser chỉ list available API, connect githubId + installationId; server lấy fullName. Unlink confirm, refetch linked repo; không xóa PR history. PR editor chọn repository đã linked, number/URL tương ứng; GitHub bị suspend/rate-limit phải xử lý 503/retry-after, không đổi sang manual verified. GitHub OAuth nếu có là permission integration, Google vẫn là login duy nhất.

## 20. Admin và lỗi quyền

Admin feature chỉ user list/status theo API; route guard kiểm role admin nhưng server phải xác minh lại. Không có super-admin xem task mọi workspace. Owner vẫn phải chuyển quyền trước suspend theo policy, last admin/self suspend bị từ chối. Status form cần reason, confirmation và busy; denied/conflict giữ item hiện tại.

Lỗi quyền phải có distinct state: chưa login (401), suspended (403), forbidden (403), inaccessible resource (404), dependency unavailable (503). Không render dữ liệu stale phía sau dialog forbidden. Khi session role/membership thay đổi, invalidation theo account/resource, không chỉ hide sidebar.

## 21. Shared components và tiêu chuẩn UI

Tạo AppButton/AppLoading/AppErrorView/AppEmptyView/ConfirmDialog/Pagination, date/progress formatter và layout constraints. Không thêm workspace business vào shared/widgets. Strings tập trung ARB + Flutter gen-l10n nếu hỗ trợ vi/en; không đặt HTTP error text làm translation key. Locale đổi không reset filter/session.

Form state phân biệt pristine/dirty/invalid/submitting/success/conflict; async command kết thúc sau route dispose không show snackbar bằng context cũ. Toast chỉ xác nhận sau server commit. Chi tiết lỗi có correlationId để hỗ trợ, không token/stack. Deadlines hiển thị timezone/format rõ, không âm thầm midnight UTC khi user chọn ngày địa phương.

Keyboard shortcuts chỉ khi không focus text editor; focus traversal predictable; dialogs trả focus về nút mở. Tooltip/semantics cho icon-only buttons, status không chỉ phân biệt bằng màu, contrast đủ, text scale và zoom 200%. Kéo thả có menu thay thế, không phụ thuộc hover trên Android.

## 22. F08 — Android adapter và platform boundaries

### 22.1. lib/core/platform/google_sign_in_android.dart

```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'google_sign_in_gateway.dart';

final class AndroidGoogleSignInGateway implements GoogleSignInGateway {
  AndroidGoogleSignInGateway(this.auth);
  final FirebaseAuth auth;
  Future<void>? _initialization;

  Future<void> initialize() {
    return _initialization ??= GoogleSignIn.instance.initialize();
  }

  @override
  Future<void> signIn() async {
    await initialize();
    final account = await GoogleSignIn.instance.authenticate();
    final googleToken = account.authentication.idToken;
    if (googleToken == null) {
      throw StateError('Google did not provide an ID token');
    }
    await auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: googleToken),
    );
  }

  @override
  Future<void> signOut() async {
    await auth.signOut();
    await initialize();
    await GoogleSignIn.instance.signOut();
  }
}
```

Snippet dùng google_sign_in API hiện đại singleton initialize/authenticate; nếu project dùng API cũ, nâng/migrate có kiểm thử thay vì trộn constructors. Web dùng Firebase popup mục 6, không gọi authenticate() của plugin Web. Tạo adapter theo kIsWeb/TargetPlatform ở composition, không import dart:io vào shared file. Nếu initialize thiếu serverClientId kiểm google-services.json/Gradle; không nhét Firebase API key vào serverClientId.

Test debug SHA và release/Play signing khác nhau; debug login pass không chứng minh production app pass. Emulator API host khác localhost browser. File picker/external link navigation cũng đi qua gateway; platform permission chỉ xin khi có use case, không xin storage rộng chỉ để upload một ảnh.

## 23. Security, caching và observability frontend

- API/R2/Firebase CORS/authorized domain là ba cấu hình riêng; browser CORS không thay server auth.
- Không log signed URL, bearer token, invitation/upload token, document content hoặc raw response PII. Logger có allowlist event/code/correlationId và scrub ngay tại boundary.
- Provider cache key gồm account/workspace/resource/filter; logout đổi account dọn scope ngay cả route còn mounted. App background/resume hoặc focus tab refetch resource cần cập nhật, có throttle, không polling toàn bộ board mỗi giây.
- Preferences chỉ view/theme/locale, không user documents/session tokens. Offline mode mặc định read-error + draft in-memory, chưa có durable mutation queue.
- Không render HTML/script từ document/link. External URL chỉ HTTPS và backend trusted install URL; không mở javascript:/data: từ input.
- Signed URL memory cache hết hạn ngắn; không persist hoặc prefetch toàn bộ ảnh private vô hạn. Nếu membership bị remove, URL đã cấp có thể còn hiệu lực đến TTL: mô tả đúng giới hạn, không quảng cáo revoke tức thì.
- Query 401 refresh bounded; 429 đọc Retry-After; HTTP timeout command có thể đã commit; mọi retry có user feedback. Không chặn double-submit bằng debounce thay CAS backend.
- Đo startup, route render, board scrolling, ảnh memory, network waterfall bằng DevTools; ghi dataset/bản build/trình duyệt/máy. Chưa đo không báo 60fps hoặc load time đạt.

Nếu thêm crash reporting như Crashlytics/Sentry cần review dữ liệu gửi, adapter và dependency riêng; không tự cài analytics thu document/token để debug. Global error handler FlutterError/PlatformDispatcher phải giữ developer visibility và chỉ report dữ liệu đã scrub, không catch rồi show success.

## 24. F09 — Kiểm thử theo từng tầng

### 24.1. Pure domain tests

Tạo test TaskStatus.parse, deadline boundary, evidence union, query equality/normalization; không mirror getters một cách máy móc. Fixtures IDs/date/document giả hợp lệ, không token thật. Ví dụ:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:planner_frontend/features/tasks/domain/entities/task_status.dart';
import 'package:planner_frontend/features/tasks/domain/policies/task_deadline.dart';

void main() {
  test('100 percent in-progress is still overdue; in-review is not', () {
    final now = DateTime.utc(2026, 12, 2, 12);
    final due = now.subtract(const Duration(seconds: 1));
    expect(isTaskOverdue(
      dueAt: due, serverNow: now, status: TaskStatus.inProgress,
    ), isTrue);
    expect(isTaskOverdue(
      dueAt: due, serverNow: now, status: TaskStatus.inReview,
    ), isFalse);
  });
}
```

### 24.2. ViewModel tests

Fake WorkspaceRepository trả typed Result, có Completer để điều khiển thứ tự. ProviderContainer override repo, listen provider để giữ autoDispose sống trong test, gọi vm.load, kiểm busy/success/error/page. Dispose subscription/container cuối test. Không test bằng Firebase/backend thật trong unit test.

Board tests bắt buộc: request A cũ hoàn tất sau B mới; dispose trước completion; logout/account switch khi request pending; load next page fail giữ items; duplicate IDs không nhân đôi; 409 edit giữ draft; approve timeout không tự gửi lần hai.

### 24.3. Widget tests

Override providers/gateways, render loading/empty/error/partial-page/conflict/suspended. Bấm action thấy busy + không double-submit; keyboard tab/focus/drop menu hoạt động. Responsive test widths nhỏ/rộng, text scale lớn; không chỉ screenshot một màn hình mặc định.

### 24.4. Web integration runner

`test_driver/integration_test.dart`:

```dart
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
```

Tạo `integration_test/workspace_task_flow_test.dart` bằng IntegrationTestWidgetsFlutterBinding.ensureInitialized(), import app entry, pump, điều khiển flow. Unit tests đã fake session không thay kiểm thử Google popup thật. Auth Google cross-window có giới hạn automation; chọn test environment riêng và ghi manual/live steps rõ ràng, không dùng password flow thay Google-only rồi báo Google pass.

Trong terminal riêng, chạy ChromeDriver tương thích Chrome; sau đó:

```powershell
flutter drive -d web-server --driver=test_driver/integration_test.dart --target=integration_test/workspace_task_flow_test.dart --dart-define-from-file=config/development.json
```

Nếu Flutter SDK yêu cầu ChromeDriver options/port khác, đối chiếu hướng dẫn runner chính thức. Không coi chỉ `flutter test` là đã chạy browser integration. Android dùng device/emulator và `flutter test integration_test` theo SDK, Firebase project development, hai tài khoản test khác nhau.

### 24.5. Acceptance matrix

| Flow | Case tối thiểu |
|---|---|
| Auth | Popup cancel, wrong project, bootstrap unavailable, suspended, logout/account switch |
| Workspace | Owner/member, join revoked/expired, invite email mismatch, transfer/leave conflict |
| Task | Multi-assignee/standalone, document schema mismatch, unknown enum, search race, UTC overdue |
| Move | Concurrent version, target topic khác workspace denied, rollback preview, keyboard alternative |
| Upload | MIME/size fail, 100% PUT nhưng complete fail, expired URL, không gửi Firebase header tới R2 |
| Review | Self-review denied, stale submission, version tăng do comment, two reviewers race, snapshot không đổi |
| GitHub | Callback state hết hạn, unrelated installation denied, repository unlink/suspend |
| Web | Refresh nested URL, browser back/forward, invite fragment scrub, CORS/static fallback |
| Android | Debug và release Google sign-in, network host, touch/file picker |

## 25. F10 — Build, CI và triển khai

### 25.1. Lệnh kiểm tra

Từ repo frontend sau khi code đủ các file/import:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter build web --release --dart-define-from-file=config/production.json
```

Chỉ đưa folder tồn tại vào format. Dev format sửa file dùng dart format, CI dùng check. Nếu DTO codegen thì generate trước analyze. Không dùng --no-pub để bỏ qua dependency thiếu. Build config production là public API URL thật và Firebase options production đã chọn, không dùng file example localhost để release.

CI theo thứ tự: checkout → đúng Flutter SDK → pub get theo lock → codegen nếu cần → format check → analyze → unit/widget tests → browser integration trên test env nếu sẵn → build Web → upload build artifact và report. Secrets ký Android đưa qua CI secret manager, không commit keystore/password; Firebase client config có thể public nhưng phải đúng môi trường.

### 25.2. Static hosting Web

Deploy `build/web/` lên static host HTTPS. Rewrite route ứng dụng chưa có static file về index.html; `/api/*` nếu reverse proxy phải đi API, không trả HTML. Cache index/bootstrap metadata ngắn hoặc no-cache, hashed assets có thể immutable; asset không hash không cache vĩnh viễn. Không ghi đè file kiểu deploy nửa chừng; dùng release directory/version và chuyển atomic symlink hoặc cơ chế host tương đương.

Nếu host dưới subpath, cấu hình `flutter build web --base-href /planner/` cùng router/hosting policy và test asset URLs; không tự dùng subpath khi đang cấu hình root. Kiểm base href trailing slash, worker/asset paths, auth callback URLs.

Release smoke: Google login, nested task URL refresh, API CORS, R2 PUT/GET CORS, session bootstrap, unauthorized resource, image signed URL, submission reviewer khác. Rollback cả artifact + public config/Firebase mapping tương ứng; backward compatibility API cần được giữ trong rollback window. Không deploy source maps public nếu policy không cho phép chứa source/private info.

### 25.3. Android build

```powershell
flutter build appbundle --release --dart-define-from-file=config/production.json
```

Chỉ chạy sau signing config, applicationId và Firebase production fingerprints đúng. Build pass không chứng minh Google login của file app bundle trên Play hoạt động; cài internal test track để xác minh Play signing certificate flow. Không đưa service-account backend vào app bundle.

## 26. Troubleshooting theo triệu chứng

| Triệu chứng | Kiểm tra theo thứ tự |
|---|---|
| Config invalid lúc mở app | Có dart-define chưa; API URL đúng `/api/v1`, không slash cuối/query/credential; production HTTPS |
| Popup bị chặn | Gọi từ user click; authorized domains; browser policy; không gọi trong build/redirect |
| Android Google canceled bất thường | Đúng package/SHA/Web client entry, google-services Gradle, serverClientId nếu cần; phân biệt user cancel |
| Login Firebase thành công nhưng API 401 | Gửi Firebase ID token, không Google token; backend Firebase project; header redaction; expiry/revoke |
| Firebase logged in nhưng app quay login liên tục | Session bootstrap/error state, redirect loop, UID stream token refresh bị bootstrap lại |
| API trả HTML/FormatException | Sai baseURL/proxy/rewrite; static host nuốt API route; không thay DTO parser bằng dynamic workaround |
| Refresh /tasks/:id trả 404 server | Hosting fallback path, route ordering, IDs ở URL, không extra-only |
| Board lẫn dữ liệu account khác | Provider keys và account-scope invalidation; pending requests user cũ hoàn tất sau logout |
| Save/approve 409 | expectedVersion, current submission, task vừa có comment/update; refetch/giữ draft |
| PUT R2 lỗi nhưng API hoạt động | Upload Dio riêng, signed headers/expiry, R2 CORS đúng Web origin, không Firebase Authorization |
| Ảnh cũ mất sau edit | Có giữ snapshot asset references, download scope, signed URL TTL; không tự xóa storage |
| API 403 dù nút đang bật | Membership vừa đổi, snapshot assignee, owner/admin khác nhau; reload capability, không bypass |
| Riverpod disposed error | Async completion ref.mounted/generation, cancel subscriptions/timers, provider scope/logout lifecycle |

## 27. Checklist bàn giao và mapping requirements

| Requirement snapshot | Frontend feature | Phase/gate |
|---|---|---|
| Rows 3–5: Google login/logout, không đổi mật khẩu | auth | F02, F08 |
| Row 6: tên profile | profile | F03 |
| Rows 7–10: workspace/invite/info/settings | workspaces | F03 |
| Row 11: nhiều GitHub repo | github_integrations | F07 |
| Row 12: topic | topics | F04 |
| Rows 13–15: task standalone/document/mention | tasks + assets | F04–F05 |
| Rows 16–19: status/progress/history/multi-assignee | tasks + task_updates | F04, F06 |
| Row 20: update/submission reviews | task_reviews | F06 |
| Row 21: PR evidence | github_integrations + task_reviews | F06–F07 |
| Rows 22–24: key/title/search/filter | tasks | F04 |
| Row 25: ảnh description và preview | assets/document widgets | F05 |
| Rows 26–27: kéo thả/List/Kanban | tasks/topics | F04 |
| Rows 28–30: progress≠done, summary/evidence, deadline | task_updates/task_reviews/tasks | F04–F06 |

Checklist trước khi gọi sản phẩm hoàn chỉnh:

- [ ] Tất cả rows trên có UI/use case/DTO/API integration và case kiểm thử tương ứng, pending ghi rõ.
- [ ] Không còn TODO/UnimplementedError/skeleton provider override thiếu trong đường chạy production.
- [ ] Không Dio/Firebase/Flutter import trong domain; không direct HTTP từ View; không data implementation import chéo feature.
- [ ] Không token/secret/signed URL trong preferences/logs/fixtures; account đổi không thấy dữ liệu cũ.
- [ ] Google Web/Android thật, profile bootstrap và revoked/suspended semantics đã xác minh.
- [ ] Task document, asset, version/history/submission snapshot và review policy khớp backend.
- [ ] Unit/widget tests và integration/manual live evidence phân biệt rõ; không coi skipped là pass.
- [ ] Analyze/build/format check sạch trên source cuối cùng; có report runtime/browser/SDK/dataset.
- [ ] Release Web refresh route/HTTPS/CORS và Android Play signing smoke đã đạt.

## 28. Cách dùng tài liệu và giới hạn code mẫu

Đọc architecture doc để nắm cây thư mục, rồi theo F00→F10. Mỗi phase làm một vertical slice thật: entity/contract → DTO/data source/implementation → ViewModel/state → View/widget → tests → live integration khi backend có API.

Guide này cung cấp code nền tảng và workspace slice theo file; các feature khác có implementation recipes/DTO/action/policy/test gates, không phải một repo Flutter đã hoàn thành sẵn để copy toàn bộ một lần. Các snippet expression, domain test và file không có import đầy đủ được ghi rõ theo ngữ cảnh. Chỉ báo app compile/test/live pass sau khi dựng đủ file, dependency, Firebase options và backend integration, không suy ra từ đoạn code đã được parse.

Nếu cần phát triển sau này: ghi quyết định thay đổi scope/contract trước, cập nhật cả guide backend/architecture/DTO/tests. Không tự thêm queue offline, token backend riêng, quyền admin vượt tenant hoặc biến task done theo PR merge vì dễ làm UI.

## 29. Tài liệu chính thức để đối chiếu API

- Flutter app architecture: https://docs.flutter.dev/app-architecture/guide
- Flutter recommendations: https://docs.flutter.dev/app-architecture/recommendations
- Flutter URL path strategy: https://docs.flutter.dev/ui/navigation/url-strategies
- go_router: https://pub.dev/packages/go_router
- Dio API: https://pub.dev/packages/dio
- Riverpod 3 migration/retry: https://riverpod.dev/docs/3.0_migration
- Riverpod auto disposal: https://riverpod.dev/docs/concepts2/auto_dispose
- Firebase setup Flutter: https://firebase.google.com/docs/flutter/setup
- Firebase Google Flutter: https://firebase.google.com/docs/auth/flutter/federated-auth
- google_sign_in migration: https://github.com/flutter/packages/blob/main/packages/google_sign_in/google_sign_in/MIGRATION.md
- Flutter integration tests: https://docs.flutter.dev/testing/integration-tests
- Flutter Web deployment: https://docs.flutter.dev/deployment/web
- Flutter Android release: https://docs.flutter.dev/deployment/android

Các policy, folder names, phase/gate và mapping Planner trong guide là thiết kế cho project; tài liệu Flutter/Riverpod/Firebase mô tả API nền tảng, không quy định nguyên cây folder Planner.

## 30. Trạng thái kiểm chứng dự án và tài liệu

- **Bản soạn gốc (02/12/2026)**: Đã kiểm tra cân bằng code fences, đường dẫn Markdown tương đối và JSON mẫu trên Dart `3.14.0`.
- **Cập nhật sau khi triển khai `planner-frontend/` (04/12/2026)**:
  - Dự án `planner-frontend/` đã được scaffold và cài đặt hoàn chỉnh toàn bộ `app/`, `core/`, `shared/` và 10 features nghiệp vụ bám sát thiết kế [Planner – Figma](https://www.figma.com/design/1t68CVCwEiSqVOYIpgMzce/Planner?node-id=0-1), bao gồm font `Lexend` local, 51 SVG vector local và `DemoMode` cô lập trong `lib/app/di/demo_repositories.dart`.
  - Đã chạy và vượt qua toàn bộ 4 cổng kiểm tra trên **Flutter `3.50.1` / Dart `3.14.0`**:
    1. `dart format --output=none --set-exit-if-changed lib test` → **0 file thay đổi (Pass)**.
    2. `flutter analyze` → **No issues found (Pass)**.
    3. `flutter test` → **9/9 tests passed** (`config_and_document_test.dart`, `architecture_boundary_test.dart`, `widget_test.dart`).
    4. `flutter build web --release --dart-define-from-file=config/production.json` → **Build `build/web` + Wasm dry-run thành công (Pass)**.
  - **Giới hạn minh bạch cần kiểm chứng tiếp khi lên môi trường live**: Các bài kiểm thử tự động hiện tại dùng unit/boundary/widget tests và `DemoMode` cô lập; trước khi phát hành production cần cấu hình Firebase project thật (`flutterfire configure` hoặc `FIREBASE_*` defines), bật `planner-backend` + MongoDB + Redis + Cloudflare R2 + GitHub App dev để chạy nghiệm thu live E2E theo mục 24.4–25.2.
