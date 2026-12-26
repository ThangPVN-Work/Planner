# Planner Frontend (`planner_frontend`)

Deploy **Web + Backend chung domain** trên Coolify: xem [hướng dẫn Compose](../deploy/README.md).
`Dockerfile` build Flutter Web production; Nginx phục vụ SPA và proxy `/api/*`
qua Docker tới backend. Chỉ frontend được gắn domain trong Coolify.

Ứng dụng **Flutter Web** của Planner bám theo [thiết kế web](https://www.figma.com/design/1t68CVCwEiSqVOYIpgMzce/Planner?node-id=212-1838) và kiến trúc `PLANNER_FLUTTER_WEB_ARCHITECTURE.md`.

Giao diện web theo [User flows](https://www.figma.com/design/1t68CVCwEiSqVOYIpgMzce/Planner?node-id=247-6271). Trên desktop chọn Board, List, Calendar, Gantt, My tasks hoặc hàng đợi duyệt. Owner có thể nhập Excel/JSON. Xem [hợp đồng API](docs/api_contract.md) để biết trạng thái và các trường hỗ trợ.

Web dùng được trên điện thoại, tablet và desktop. Dưới 1100 px, header dùng menu gọn và bộ chọn chế độ xem. Dưới 1000 px, Board chọn từng trạng thái, List và My tasks hiển thị thẻ. Trên điện thoại, Calendar hiển thị công việc theo ngày, Gantt cuộn ngang. Bộ lọc có thể thu gọn và nút thao tác có vùng bấm tối thiểu 48 px.

Bảng lấy các trang task để tính tiến độ, lọc và hiển thị lịch. Thông báo và trạng thái đã đọc lưu theo tài khoản/workspace ở backend. Lô import lưu cấu hình ghép cột, dữ liệu dòng và kết quả để mở lại hoặc thử lại sau khi tải lại trang. Mã dòng cố định giúp tránh tạo trùng khi mất phản hồi. Import XLSX/JSON tối đa 10 MB, 1000 dòng.

Màn hình và luồng web đang dùng được ghi tại [checklist đối chiếu Figma](../docs/frontend/FIGMA_IMPLEMENTATION_CHECKLIST.md). Firebase, R2 và GitHub thật được để nghiệm thu sau.

`test/responsive_test.dart` kiểm tra các luồng web ở 320, 390, 768 và 1440 px, màn hình ngang 844 × 430 px, chữ tăng 20% trên màn hình hẹp và tình huống bàn phím chiếm chỗ. Test còn kiểm tra mở bộ lọc và import JSON qua các bước ghép cột, xem trước và tạo task. Đây là widget test dùng dữ liệu demo. Vẫn cần kiểm tra tích hợp với đăng nhập, upload và trình duyệt trên thiết bị thật khi có môi trường chạy đầy đủ.

## 1. Kiến trúc & Quy ước Kỹ thuật

- **SDK & UI Package**: **Flutter `3.50.1` / Dart `^3.14.0`**. Trên SDK này, toàn bộ widget/theme Material được import từ `package:material_ui/material_ui.dart` (`material_ui: ^1.11.1`) thay vì `package:flutter/material.dart`. Cấm dùng `dart:io` trong `lib/` để biên dịch sạch cho cả JS và WebAssembly (`--wasm`).
- **Kiến trúc**: Feature-first Modular MVVM (`presentation → domain ← data`). Tầng `domain/` hoàn toàn là Pure Dart (được kiểm tra tự động bởi `test/features/architecture_boundary_test.dart`).
- **Quản lý trạng thái & DI**: `flutter_riverpod` (`^3.0.0` — `Notifier`, `FutureProvider.autoDispose.family`) khai báo tập trung tại `lib/app/di/`.
- **Routing**: `go_router` (`^17.0.0`, `usePathUrlStrategy()`, deep link trực tiếp, giữ `PendingDestinationStore` nội bộ theo allowlist, tự xóa fragment `#token=...` khỏi thanh địa chỉ).
- **HTTP & Upload**: `dio` (`^5.9.0`) với 2 client độc lập:
  - `ApiClient`: gắn `Authorization: Bearer <Firebase ID Token>` theo allowlist origin, đồng bộ độ lệch giờ từ header `Date` vào `SystemClock`, single-flight refresh cho request đọc `GET`/`HEAD` bị `401`, không tự replay các lệnh ghi.
  - `UploadClient`: chỉ gửi `PUT` bytes HTTPS lên signed URL Cloudflare R2 mà **không** đính kèm header xác thực Firebase.
- **Design System chuẩn Figma**:
  - Palette ấm áp: `#FFEFD3` Cream, `#FAF8F5` Warm Canvas, `#6CB0AF` Teal Primary, `#F4A89B` Coral Secondary, `#FFF2A8` Butter Yellow, `#1E293B` Slate Charcoal, `#E2D9C8` Warm Border.
  - Typography: font biến thiên **Lexend** đóng gói local (`assets/fonts/Lexend-VariableFont_wght.ttf`).
  - Vector Assets: **51 file SVG** local (`assets/images/mascot_pip_{170,76,56,30}.svg` cho linh vật **Penguin Pip** + 47 Lucide/brand icons trong `assets/icons/`).

## 2. Chạy ứng dụng trên Web (Development)

```powershell
cd d:\code\Planner\planner-frontend
flutter run -d chrome --web-port 8080 --dart-define-from-file=config/development.example.json
```

> **Lưu ý khi chưa cấu hình Firebase client**: Trên màn hình Đăng nhập sẽ hiển thị nút **"Xem trước giao diện mẫu (Demo Mode)"** (hoặc bật sẵn bằng `--dart-define=DEMO_MODE=true`). Chế độ này sử dụng bộ `Demo*Repository` cô lập trong `lib/app/di/demo_repositories.dart`, gắn thanh nhãn vàng `CHẾ ĐỘ DEMO MẪU` rõ ràng trên đầu trang và không bao giờ trộn dữ liệu giả vào remote data sources thật.

## 3. Kiểm tra chất lượng & Build Production

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release --dart-define-from-file=config/production.json
```

## 4. Tài liệu Kỹ thuật & Guideline

- **Guideline bắt buộc cho AI Agent & Developer**: [AGENTS.md](AGENTS.md)
- **Kiến trúc, ranh giới layer & ánh xạ màn hình Figma**: [docs/architecture.md](docs/architecture.md)
- **Đối chiếu API Contract với `planner-backend`**: [docs/api_contract.md](docs/api_contract.md)
- **Xác thực Google, Session State Machine & Biến môi trường**: [docs/auth_and_environments.md](docs/auth_and_environments.md)
- **Hợp đồng `DisNoteDocument` & Quy trình Upload R2**: [docs/document_and_assets.md](docs/document_and_assets.md)
- **Kiểm thử & Phát hành Static Web / Android**: [docs/testing_and_release.md](docs/testing_and_release.md)

## Chuỗi hiển thị và constants

Nguồn chuỗi tiếng Việt là `lib/core/l10n/app_vi.arb`. Chạy `dart run tool/generate_strings.dart` sau khi sửa catalog để cập nhật `AppStrings`, title/description HTML và PWA manifest. Sau đó chạy `dart format lib test tool`.

`dart run tool/check_strings.dart` kiểm tra UI copy, placeholder, mã lỗi và đường dẫn API. Kiểm tra này cũng chạy trong `flutter test`. Không sửa tay file AppStrings được sinh tự động. Dự án dùng catalog tiếng Việt cố định; chưa có chức năng chuyển ngôn ngữ VI/EN.

Mã lỗi ở `FailureCodes`, API path ở `ApiPaths`, chế độ xem ở `TaskViewModes`. Các giá trị API, field JSON, nội dung người dùng, URL và dữ liệu được máy chủ trả về giữ nguyên contract, không đưa vào bản dịch UI. Giới hạn import nằm trong `TaskImportLimits`.

Chi tiết kiểm tra tại [báo cáo rà soát code](../docs/frontend/CODE_HYGIENE_AUDIT.md).
