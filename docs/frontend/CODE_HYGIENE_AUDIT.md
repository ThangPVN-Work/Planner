
# Rà soát độ đầy đủ và chất lượng mã Planner Web

## Phạm vi và kết luận

Đợt này rà mã nguồn frontend/backend, chuỗi hiển thị, contract và phần dư từ giao diện trước. Nội dung UI được giữ nguyên; không thay thiết kế hay nối Firebase/R2/GitHub thật.

Các màn hình và luồng đã triển khai theo [checklist Figma](FIGMA_IMPLEMENTATION_CHECKLIST.md). Trạng thái triển khai mã nguồn không đồng nghĩa đã nghiệm thu production hoặc đã đối chiếu từng pixel trên mọi thiết bị.

## Những điểm đã sửa

- Tách hơn 1.000 vị trí literal ra catalog `planner-frontend/lib/core/l10n/app_vi.arb`; bỏ các bản dịch không còn nơi dùng sau khi dọn widget cũ.
- Sinh `AppStrings` dạng Dart thuần. Câu có biến dùng hàm với placeholder, giữ Unicode, dấu nháy, dấu dollar và xuống dòng.
- Metadata title/description HTML và PWA manifest được đồng bộ từ cùng catalog.
- Gom mã lỗi frontend vào `FailureCodes`, đường dẫn API vào `ApiPaths`, view mode vào `TaskViewModes`; tách giới hạn và trạng thái import khỏi nhãn UI.
- Gom route backend vào `ApiRoute`, thông báo nghiệp vụ vào enum/constant, diagnostics persistence vào `PersistenceErrorMessage`.
- Kiểm thử giữ nguyên 59 route và chặn thêm literal route trong controller.
- Bỏ nhánh thông báo local và nhánh topic cũ trong Board, cùng trạng thái đọc local không còn dùng.
- Bỏ sidebar, model điều hướng cũ và các widget Kanban/Card/List không còn tham chiếu. Giữ helper xác định workspace scope.
- Bỏ controller đổi tên workspace dư. Tách View/State/ViewModel của Admin; reset và kiểm tra scope tài khoản khi nhận kết quả bất đồng bộ.
- Giữ Modular Monolith, MVVM, pure Dart domain, import ESM .js, dual ApiClient/UploadClient và MongoDB standalone không dùng transaction.

## Quy tắc chống tái xuất hiện

`flutter test` có kiểm tra chuỗi UI, đồng bộ code sinh/catalog, placeholder, metadata web, đường dẫn API và ranh giới View/ViewModel. Backend test kiểm tra metadata của 59 route và cấm literal trong decorator định tuyến.

Chạy thủ công từ frontend:

```powershell
dart run tool/generate_strings.dart --check
dart run tool/check_strings.dart
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release
```

Catalog hiện là tiếng Việt cố định với các thuật ngữ theo Figma. Chưa có bộ dịch tiếng Anh hay chức năng chuyển ngôn ngữ. Khóa JSON, enum/protocol, regex, URL, nội dung người dùng và dữ liệu lịch sử từ server không được dịch như copy giao diện.

## Những phần chưa thể chốt hoàn chỉnh 100%

- Chưa nghiệm thu E2E với Firebase Google Sign-In, upload/download R2 và GitHub App/webhook thật, theo phạm vi đã hoãn.
- Chưa nghiệm thu trên tên miền/Coolify production thật trong đợt rà soát này.
- Contract còn ghi hai API dự kiến chưa mở: danh sách tài khoản Admin và sắp xếp lại Topic. Không tạo UI giả gọi hai endpoint này; xem `planner-frontend/docs/api_contract.md`. Đây là các mục ngoài luồng Figma web đang nghiệm thu.

Kết quả unit/widget và MongoDB standalone dùng cổng xác thực/tích hợp được giả lập, không thay thế các kiểm thử dịch vụ thật ở trên.
