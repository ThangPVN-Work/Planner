// GENERATED CODE - DO NOT EDIT.
// ignore_for_file: unnecessary_brace_in_string_interps
// Source: lib/core/l10n/app_vi.arb. Run dart run tool/generate_strings.dart.
// Vietnamese display strings; wire values belong to domain contracts.
abstract final class AppStrings {
  static const adminActiveHoatDong = "Active (Hoạt động)";
  static const adminApDungTrangThai = "Áp dụng trạng thái";
  static const adminCapNhatTrangThaiNguoiDung =
      "Cập nhật trạng thái người dùng";
  static String adminDaCapNhat(Object? p0, Object? p1) =>
      "Đã cập nhật: ${p0} (${p1})";
  static const adminDanhRiengChoSystemAdminVaiTro =
      "Dành riêng cho System Admin. Vai trò Admin không cấp quyền truy cập trái phép vào nội dung riêng tư của các Workspace.";
  static const adminExpectedUserObjectFromPatchStatus =
      "Expected user object from PATCH status";
  static const adminMongoUserId24CharObjectid =
      "Mongo User ID (24-char ObjectId)";
  static const adminMongoUserIdPhaiGomDung24 =
      "Mongo User ID phải gồm đúng 24 ký tự thập lục phân (hex).";
  static const adminQuanTriTaiKhoanHeThong = "Quản trị tài khoản hệ thống";
  static const adminSuspendedTamNgung = "Suspended (Tạm ngưng)";
  static const adminTrangThaiHopDongApiBackendEndpoint =
      "Trạng thái hợp đồng API Backend: Endpoint PATCH /admin/users/:userId/status đã hoạt động. Endpoint GET /admin/users (danh sách toàn hệ thống) hiện chưa được mở trên UsersController nên không giả lập danh sách.";
  static const adminTrangThaiMoi = "Trạng thái mới";
  static const adminViDu674000000000000000000002 =
      "Ví dụ: 674000000000000000000002";
  static const appAnhDinhKem = "Ảnh đính kèm";
  static const appApiBaseUrlMustBeAnAbsolute =
      "API_BASE_URL must be an absolute HTTP(S) URL ending with /api/v1.";
  static const appApiLayTaskTheoKhoangNgay = "API lấy task theo khoảng ngày";
  static const appAppconfigMustBeOverriddenAtBootstrap =
      "AppConfig must be overridden at bootstrap.";
  static const appAuthentication = "Authentication";
  static const appBanCoMuonDangXuatKhoiPlanner =
      "Bạn có muốn đăng xuất khỏi Planner?";
  static const appBanKhongCoQuyenThucHienThao =
      "Bạn không có quyền thực hiện thao tác này.";
  static const appBanKhongTheThucHienThaoTac =
      "Bạn không thể thực hiện thao tác này trong trạng thái hiện tại.";
  static const appBanNopReviewNayKhongConLa =
      "Bản nộp review này không còn là phiên bản hiện hành của task.";
  static String appBanThaoTacQuaNhanhVuiLong(Object? p0) =>
      "Bạn thao tác quá nhanh. Vui lòng thử lại${p0}.";
  static const appBoSungBoLocCongViec = "Bổ sung bộ lọc công việc";
  static const appCaNhan = "Cá nhân";
  static const appCaiDatChung = "Cài đặt chung";
  static const appCalendarViewTheoThang = "Calendar view theo tháng";
  static const appCheDoDemoMauDuLieuXem =
      "CHẾ ĐỘ DEMO MẪU · Dữ liệu xem trước, không ghi lên máy chủ thật.";
  static const appChiTietTask = "Chi tiết task";
  static const appChinhSuaHoSoCaNhan = "Chỉnh sửa hồ sơ cá nhân";
  static const appChoPhepCapNhatDisplayNameVa =
      "Cho phép cập nhật Display Name và giữ nguyên email Google OAuth2.";
  static const appChuaDangNhap = "Chưa đăng nhập.";
  static const appChuaGiao = "Chưa giao";
  static const appChuaPhanNhom = "Chưa phân nhóm";
  static const appChuaXacMinhDuocQuyenCaiDat =
      "Chưa xác minh được quyền cài đặt GitHub App cho Workspace này.";
  static const appChuyenDoiTrangThaiCongViecKhong =
      "Chuyển đổi trạng thái công việc không hợp lệ theo quy trình (ví dụ task đang In Review hoặc Done cần mở lại trước khi chỉnh sửa).";
  static const appChuyenWorkspace = "Chuyển workspace";
  static const appConfigJsonMustBeAnObject = "Config JSON must be an object.";
  static const appCongViecDaDuocCapNhatBoi =
      "Công việc đã được cập nhật bởi thành viên khác. Bản nháp của bạn được giữ lại — vui lòng tải lại dữ liệu mới nhất trước khi lưu.";
  static const appDaXayRaLoiNgoaiDuKien =
      "Đã xảy ra lỗi ngoài dự kiến. Vui lòng thử lại.";
  static String appDangHienThiMuc(Object? p0) => "Đang hiển thị ${p0} mục";
  static const appDangNhapBangGoogleFirebase =
      "Đăng nhập bằng Google (Firebase)";
  static const appDangTaiDuLieu = "Đang tải dữ liệu...";
  static const appDangXuatTaiKhoan = "Đăng xuất tài khoản?";
  static const appDeadlineHienThiLechMuiGio = "Deadline hiển thị lệch múi giờ";
  static const appDemoDuLieuMau = "DEMO · Dữ liệu mẫu";
  static const appDichVuTamThoiGianDoanVui =
      "Dịch vụ tạm thời gián đoạn. Vui lòng thử lại sau giây lát.";
  static const appDinhDangTaiLieuMoTaDisnotedocument =
      "Định dạng tài liệu mô tả (DisNoteDocument) không tương thích hoặc không hợp lệ.";
  static const appDocumentBlocksMustBeAList = "Document blocks must be a list.";
  static const appDocumentIdIsRequired = "Document id is required.";
  static const appDocumentMetadataMustBeAnObject =
      "Document metadata must be an object.";
  static const appDoiLinhHoatGiuaKanbanBoardVa =
      "Đổi linh hoạt giữa Kanban Board và Hierarchical List View cùng bộ lọc.";
  static String appDuLieuPhanHoiKhongDungDinh(Object? p0) =>
      "Dữ liệu phản hồi không đúng định dạng hợp đồng: ${p0}";
  static const appDuLieuPhanTrangKhongHopLe =
      "Dữ liệu phân trang không hợp lệ. Hãy tải lại.";
  static const appDungLuongTaiLieuHoacTepDinh =
      "Dung lượng tài liệu hoặc tệp đính kèm vượt quá giới hạn cho phép.";
  static const appDungLuongToiDa10Mb = "Dung lượng tối đa 10 MB.";
  static const appDuongDanBanTruyCapKhongTon =
      "Đường dẫn bạn truy cập không tồn tại hoặc không thuộc quyền truy cập hiện tại.";
  static const appDuyetCongViec = "Duyệt công việc";
  static const appExcelJson = "Excel / JSON";
  static const appFirebaseChuaDuocCauHinhChoAndroid =
      "Firebase chưa được cấu hình cho Android.";
  static const appFirebaseChuaDuocKhoiTaoTrenMoi =
      "Firebase chưa được khởi tạo trên môi trường Web.";
  static String appFormatted(Object? p0) => "+${p0}";
  static const appGanttChartTheoTopic = "Gantt chart theo topic";
  static const appGiaoDienVaCongViecCuaNhom =
      "Giao diện và công việc của nhóm.";
  static const appHaTang = "Hạ tầng";
  static const appHeThongChiHoTroDangNhap =
      "Hệ thống chỉ hỗ trợ đăng nhập bằng tài khoản Google đã xác minh email.";
  static const appHoSo = "Hồ sơ";
  static const appHoSoCaNhan = "Hồ sơ cá nhân";
  static const appHoTroLocTheoPillTopicVa =
      "Hỗ trợ lọc theo pill Topic và hiển thị bảng phân cấp.";
  static String appHoanTatTichHopPrSanSang(Object? p0) =>
      "Hoàn tất tích hợp PR #${p0} sẵn sàng review.";
  static const appHttpsIsRequiredForNonDevelopmentEnvironments =
      "HTTPS is required for non-development environments.";
  static const appHuyBo = "Hủy bỏ";
  static const appImagesPngJpegWebp = "Images (PNG, JPEG, WEBP)";
  static const appImportTask = "Import task";
  static String appInProgress(Object? p0) => "In Progress (${p0}%)";
  static String appInReview(Object? p0) => "In Review (${p0}%)";
  static String appInvalidAppEnv(Object? p0) => "Invalid APP_ENV: \"${p0}\"";
  static String appInvalidAssetid(Object? p0) => "Invalid assetId: ${p0}";
  static const appKanbanBoardKeoThaTask = "Kanban board kéo thả task";
  static const appKetNoiNhieuRepositoryTrongMotWorkspace =
      "Kết nối nhiều repository trong một workspace để kiểm tra bằng chứng PR.";
  static const appKhoiTaoCongViecMoi = "Khởi tạo công việc mới";
  static const appKhoiTaoRepoVaCauHinhOauth =
      "Khởi tạo repo và cấu hình OAuth Client Credentials";
  static const appKhongTheDuyetBanNopNay = "Không thể duyệt bản nộp này.";
  static const appKhongTheHoanTatYeuCauVui =
      "Không thể hoàn tất yêu cầu. Vui lòng thử lại.";
  static const appKhongTheKetNoiDenMayChu =
      "Không thể kết nối đến máy chủ Planner. Vui lòng kiểm tra kết nối mạng.";
  static const appKhongTheKhoiTaoCauHinhUng =
      "Không thể khởi tạo cấu hình ứng dụng";
  static const appKhongTheTaiDuLieu = "Không thể tải dữ liệu";
  static const appKhongTimThayBanNop = "Không tìm thấy bản nộp.";
  static const appKhongTimThayBanNopCoMinh =
      "Không tìm thấy bản nộp có minh chứng để mở lại.";
  static const appKhongTimThayCongViec = "Không tìm thấy công việc.";
  static const appKhongTimThayTaiNguyenHoacBan =
      "Không tìm thấy tài nguyên hoặc bạn không có quyền truy cập.";
  static const appKhongTimThayTask = "Không tìm thấy task.";
  static const appKhongTimThayTopic = "Không tìm thấy topic.";
  static const appKhongTimThayWorkspace = "Không tìm thấy workspace.";
  static const appKiemTraTienDoSauKhiChuyen =
      "Kiểm tra tiến độ sau khi chuyển trạng thái.";
  static const appLaNguoiDungToiCoTheDang =
      "Là người dùng tôi có thể đăng ký và đăng nhập chỉ thông qua phương thức sử dụng Google. Hệ thống lưu Firebase token và phân quyền WO / WM.";
  static const appLich = "Lịch";
  static const appLoImportDaThayDoiHayTai =
      "Lô import đã thay đổi. Hãy tải lại.";
  static const appMaNgoaiDaTonTai = "Mã ngoài đã tồn tại.";
  static const appMaThamGiaKhongHopLeHoac =
      "Mã tham gia không hợp lệ hoặc đã hết hạn.";
  static const appMarcus = "Marcus";
  static const appMoiThanhVienQuaEmail = "Mời thành viên qua email";
  static const appName = "Planner";
  static const appNguoiThucHienKhongTheTuPhe =
      "Người thực hiện không thể tự phê duyệt bài nộp của chính mình.";
  static const appNhomTinhNangXacThucVaQuan =
      "Nhóm tính năng xác thực và quản lý phiên đăng nhập.";
  static const appP = "P";
  static const appPlannerPenguinPipMascot = "Planner Penguin Pip Mascot";
  static const appPlannerSprintDevPlatform = "Planner — Sprint & Dev Platform";
  static const appQuanLyNguoiDung = "Quản lý người dùng";
  static const appQuanLyWorkspace = "Quản lý workspace";
  static const appQuanTriVienKhongTheTuKhoa =
      "Quản trị viên không thể tự khóa tài khoản của chính mình.";
  static const appQuocBao = "Quốc Bảo";
  static const appSensitiveTokensMustNeverBeStoredIn =
      "Sensitive tokens must never be stored in preferences.";
  static const appStandalone = "Standalone";
  static const appTaiKhoan = "Tài khoản";
  static const appTaiKhoanCuaBanHienDangBi =
      "Tài khoản của bạn hiện đang bị tạm ngưng hoạt động.";
  static const appTaiThem = "Tải thêm";
  static const appTaoButtonGoogleSignInVaTest =
      "Tạo button Google Sign-in và test luồng token refresh";
  static const appTaoOneTimeInvitationTokenGuiCho =
      "Tạo one-time invitation token gửi cho thành viên xác nhận.";
  static const appTaoTaskMoi = "Tạo task mới";
  static const appTaskDaThayDoi = "Task đã thay đổi.";
  static const appTaskDaThayDoiHayTaiLai = "Task đã thay đổi. Hãy tải lại.";
  static const appTaskDangOTrangThaiInReview =
      "Task đang ở trạng thái In Review hoặc Completed nên cần mở lại trước khi chỉnh sửa.";
  static const appTaskKhongTonTai = "Task không tồn tại.";
  static const appThang = "Thắng";
  static const appThangPhan = "Thắng Phan";
  static String appThanhVien(Object? p0) => "Thành viên #${p0}";
  static String appThanhVien2(Object? p0) => "${p0} thành viên";
  static const appThanhVienQuyen = "Thành viên & quyền";
  static const appThaoTacBaoMatYeuCauXac =
      "Thao tác bảo mật yêu cầu xác thực Google gần đây (trong 5 phút). Vui lòng đăng nhập lại rồi thực hiện.";
  static const appThietKeSchemaChoTaskVaTopic =
      "Thiết kế schema cho task và topic";
  static const appThietLapCiChoPlannerWeb = "Thiết lập CI cho planner-web";
  static const appThoatDemo = "Thoát Demo";
  static const appThongBao = "Thông báo";
  static const appThongTinWorkspaceVuaThayDoiVui =
      "Thông tin Workspace vừa thay đổi. Vui lòng làm mới trước khi lưu.";
  static const appTrangKhongTonTai404 = "Trang không tồn tại (404)";
  static const appTrungTamDuyet = "Trung tâm duyệt";
  static String appTrungTamDuyet2(Object? p0) => "Trung tâm duyệt · ${p0}";
  static String appUnsupportedDocumentFormat(Object? p0) =>
      "Unsupported document format: ${p0}";
  static String appUnsupportedSchemaversion(Object? p0) =>
      "Unsupported schemaVersion: ${p0}";
  static const appVeDanhSachWorkspace = "Về danh sách Workspace";
  static const appVerifyFirebaseIdTokenOBackend =
      "Verify Firebase ID token ở backend";
  static const appViTriKhongHopLe = "Vị trí không hợp lệ.";
  static const appVuiLongKiemTraBienMoiTruong =
      "Vui lòng kiểm tra biến môi trường APP_ENV và API_BASE_URL (phải kết thúc bằng /api/v1 và dùng HTTPS trên môi trường production).";
  static const appVuiLongNhapGhiChu = "Vui lòng nhập ghi chú.";
  static const appWorkspaceCuaBan = "Workspace của bạn";
  static const appWorkspaceOwnerCanChuyenQuyenSoHuu =
      "Workspace Owner cần chuyển quyền sở hữu cho thành viên khác trước khi rời khỏi workspace.";
  static const appXoaSachScopeCacheKhiDangXuat =
      "Xóa sạch scope cache khi đăng xuất hoặc thu hồi phiên Firebase.";
  static const appYeuCauCuaToi = "Yêu cầu của tôi";
  static const appYeuCauDaDuocHuy = "Yêu cầu đã được hủy.";
  static const appYeuCauQuaThoiGianPhanHoi =
      "Yêu cầu quá thời gian phản hồi. Vui lòng tải lại để kiểm tra trạng thái mới nhất trước khi thử lại.";
  static String assetsAnhR2DaXacThucAssetid(Object? p0, Object? p1) =>
      "Ảnh R2 đã xác thực: ${p0} (assetId: ${p1})";
  static const assetsAnhTaiLenPhaiLonHon0 =
      "Ảnh tải lên phải lớn hơn 0 B và không vượt quá 10 MB.";
  static String assetsDaTaiLen(Object? p0, Object? p1) =>
      "✓ Đã tải lên: ${p0} (${p1})";
  static const assetsDangTaiAnhDinhKem = "Đang tải ảnh đính kèm...";
  static String assetsDangXuLy(Object? p0, Object? p1) =>
      "Đang xử lý ${p0} (${p1}%)...";
  static const assetsInvalidAssetPayload = "Invalid Asset payload.";
  static const assetsInvalidAssetsItems = "Invalid assets items.";
  static const assetsInvalidAssetsPage = "Invalid assets page.";
  static const assetsInvalidCompleteJson = "Invalid complete JSON.";
  static const assetsInvalidDownloadUrlJson = "Invalid download-url JSON.";
  static const assetsInvalidUploadIntentJson = "Invalid upload-intent JSON.";
  static String assetsKhongTaiDuocAnh(Object? p0, Object? p1) =>
      "Không tải được ảnh (${p0}): ${p1}";
  static const assetsLamMoiUrl = "Làm mới URL";
  static const assetsMissingDownloadUrlFields = "Missing download-url fields.";
  static const assetsMissingUploadIntentFields =
      "Missing upload-intent fields.";
  static const assetsTaiAnhLenR2 = "Tải ảnh lên R2";
  static const assetsTaiLaiUrl = "Tải lại URL";
  static const assetsThuHoanTatLaiComplete = "Thử hoàn tất lại (Complete)";
  static String assetsUrlAnhDaHetHan(Object? p0) =>
      "URL ảnh đã hết hạn (${p0}).";
  static const authAuthenticationBackend = "Authentication · backend";
  static const authAuthenticationBackendApi = "Authentication · backend · api";
  static const authBanCanDangNhapBangGoogleDe =
      "Bạn cần đăng nhập bằng Google để tiếp tục.";
  static const authBanDaDongCuaSoDangNhap =
      "Bạn đã đóng cửa sổ đăng nhập Google.";
  static const authBatDau = "Bắt đầu";
  static const authBoardListCalendarGantt = "Board · List · Calendar · Gantt";
  static const authChaoMungDenPlanner = "Chào mừng đến Planner";
  static const authChuaTheKetNoiMayChuPlanner =
      "Chưa thể kết nối máy chủ Planner";
  static const authCongViecRoRangCaNhomCung =
      "Công việc rõ ràng.\nCả nhóm cùng tiến.";
  static const authCungNhomHoanThienYTuong = "Cùng nhóm hoàn thiện ý tưởng";
  static const authDangDangNhap = "Đang đăng nhập…";
  static const authDangNhapDeTiepTucCongViec =
      "Đăng nhập để tiếp tục công việc của bạn.";
  static const authDangNhapDuyNhatBangTaiKhoan =
      "Đăng nhập duy nhất bằng tài khoản Google.";
  static const authDangNhapGoogleKhongThanhCong =
      "Đăng nhập Google không thành công.";
  static const authDangXuatTaiKhoan = "Đăng xuất tài khoản";
  static const authExpectedJsonObjectFromAuthBootstrap =
      "Expected JSON object from /auth/bootstrap";
  static const authExpectedJsonObjectFromUsersMe =
      "Expected JSON object from /users/me";
  static const authHoanThanhVaChiaSeKetQua = "Hoàn thành và chia sẻ kết quả";
  static const authInvalidSessionUserPayload = "Invalid session user payload.";
  static const authKhongNhanDuocThongTinNguoiDung =
      "Không nhận được thông tin người dùng từ Google.";
  static const authLapKeHoachTheoDoiTienDo =
      "Lập kế hoạch, theo dõi tiến độ và hoàn thành công việc trong một không gian chung.";
  static const authLenKeHoachChoTuanMoi = "Lên kế hoạch cho tuần mới";
  static const authMotNoiChoMoiCongViec = "Một nơi cho mọi công việc";
  static const authMotNoiDeLapKeHoachTheo =
      "Một nơi để lập kế hoạch, theo dõi tiến độ và hoàn thành công việc cùng nhau.";
  static const authPhienGoogleVanHopLeNhungChua =
      "Phiên Google vẫn hợp lệ nhưng chưa thể khởi tạo phiên làm việc với backend (/auth/bootstrap).";
  static const authQuaHan09122026 = "Quá hạn · 09/12/2026";
  static const authSuDungTaiKhoanGoogleDeDang =
      "Sử dụng tài khoản Google để đăng nhập hoặc tham gia lần đầu.";
  static const authTaiKhoanDangTamNgung = "Tài khoản đang tạm ngưng";
  static const authTaiKhoanGoogleCuaBanDaBi =
      "Tài khoản Google của bạn đã bị tạm khóa bởi quản trị viên hệ thống. Mọi dữ liệu workspace cục bộ đã được dọn sạch.";
  static const authThuKetNoiLai = "Thử kết nối lại";
  static const authTiepTucVoiGoogle = "Tiếp tục với Google";
  static const authToiDaCoTaiKhoan = "Tôi đã có tài khoản";
  static String authUnknownUserRole(Object? p0) => "Unknown user role: ${p0}";
  static String authUnknownUserStatus(Object? p0) =>
      "Unknown user status: ${p0}";
  static const authXemTruocGiaoDienMauDemoMode =
      "Xem trước giao diện mẫu (Demo Mode)";
  static const commonBack = "Quay lại";
  static const commonCancel = "Hủy";
  static const commonClose = "Đóng";
  static const commonConfirm = "Xác nhận";
  static const commonMember = "Member";
  static const commonOwner = "Owner";
  static const commonReload = "Tải lại";
  static const commonRetry = "Thử lại";
  static const commonSaveChanges = "Lưu thay đổi";
  static const commonSignOut = "Đăng xuất";
  static const commonUnavailable = "—";
  static const editorChecklist = "Checklist";
  static const editorChenAnh = "Chèn ảnh";
  static const editorDanhSach = "Danh sách";
  static const editorGoiYNoiDung = "Viết nội dung hoặc gõ / để chèn khối…";
  static const editorMaCode = "Code";
  static const editorMoTaNotion = "Mô tả chi tiết";
  static const editorSlashDivider = "Đường phân cách";
  static const editorSlashEmpty = "Không tìm thấy khối phù hợp";
  static const editorSlashH1 = "Tiêu đề 1";
  static const editorSlashH2 = "Tiêu đề 2";
  static const editorSlashH3 = "Tiêu đề 3";
  static const editorSlashNumbered = "Danh sách đánh số";
  static const editorSlashTitle = "Chèn khối";
  static const editorSoanThao = "Soạn thảo";
  static const editorThemBlock = "+ Thêm dòng";
  static const editorTieuDeNho = "Tiêu đề";
  static const editorTrichDan = "Trích dẫn";
  static const editorXemTruoc = "Xem trước";
  static const fieldDeadline = "Deadline";
  static const fieldGoogleEmail = "Email Google";
  static const fieldLabel = "Label";
  static const fieldStatus = "Status";
  static const fieldTopic = "Topic";
  static String formatPercent(Object? p0) => "${p0}%";
  static String formatSeparatedPair(Object? p0, Object? p1) => "${p0} · ${p1}";
  static const ganttKhoangNgay = "Khoảng ngày";
  static const ganttToiDa31Ngay = "Khoảng ngày Gantt tối đa 31 ngày.";
  static const githubIntegrationsDaXacThucGithubApp = "Đã xác thực GitHub App!";
  static const githubIntegrationsDangXacMinhQuyenCaiDatGithub =
      "Đang xác minh quyền cài đặt GitHub App với máy chủ...";
  static const githubIntegrationsExpectedListOfConnectedrepository =
      "Expected list of ConnectedRepository.";
  static const githubIntegrationsInvalidConnectedrepositoryPayload =
      "Invalid ConnectedRepository payload.";
  static const githubIntegrationsInvalidGithubSetupResponse =
      "Invalid /github/setup response.";
  static const githubIntegrationsInvalidInstallationLinkResponse =
      "Invalid installation-link response.";
  static const githubIntegrationsKhongTheHoanTatLienKetGithub =
      "Không thể hoàn tất liên kết GitHub";
  static const githubIntegrationsMissingFieldsInInstallationLink =
      "Missing fields in installation-link.";
  static const githubIntegrationsMissingWorkspaceidInSetupResponse =
      "Missing workspaceId in setup response.";
  static const githubIntegrationsMoQuanLyGithubRepositories =
      "Mở quản lý GitHub Repositories";
  static const githubIntegrationsPhienCaiDatDaDuocXacNhan =
      "Phiên cài đặt đã được xác nhận. Bạn có thể chọn các kho mã nguồn (repositories) để gắn vào Workspace.";
  static const githubIntegrationsThieuThamSoStateHoacInstallationidTu =
      "Thiếu tham số state hoặc installationId từ GitHub callback.";
  static const graphChoDuyet = "Chờ duyệt";
  static const graphChuDe = "Chủ đề";
  static const graphChuDeDangLam = "Chủ đề / Đang làm";
  static const graphChuDeTopic = "Chủ đề (Topic)";
  static const graphChuDeTopics = "CHỦ ĐỀ (TOPICS)";
  static const graphChuaCoDuLieuDoThiCong = "Chưa có dữ liệu đồ thị công việc";
  static const graphCongViec = "Công việc";
  static String graphCongViec2(Object? p0) => "${p0} công việc";
  static const graphCongViecTask = "Công việc (Task)";
  static const graphCongViecTasks = "CÔNG VIỆC (TASKS)";
  static const graphDangLam = "Đang làm";
  static const graphDangThucHien = "Đang thực hiện";
  static const graphDatLai100 = "Đặt lại 100%";
  static const graphDongEsc = "Đóng (Esc)";
  static const graphExpectedWorkspacegraphJsonObject =
      "Expected WorkspaceGraph JSON object.";
  static const graphFitView = "Fit view";
  static const graphHanChot = "Hạn chót";
  static const graphHayTaoChuDeVaCongViec =
      "Hãy tạo chủ đề và công việc đầu tiên để hệ thống tự động dựng sơ đồ liên kết.";
  static const graphHoanTat = "Hoàn tất";
  static const graphKhongCoLienKetNaoTrongBo =
      "Không có liên kết nào trong bộ lọc hiện tại.";
  static const graphKhongTheTaiSoDoWorkspace = "Không thể tải sơ đồ Workspace";
  static const graphKhongTimThayLienKetPhuHop =
      "Không tìm thấy liên kết phù hợp";
  static String graphLienKetTrucTiep(Object? p0) =>
      "LIÊN KẾT TRỰC TIẾP (${p0})";
  static const graphMoChiTietCongViec = "Mở chi tiết công việc";
  static const graphNhacToiMention = "Nhắc tới (@mention)";
  static const graphPhongTo = "Phóng to (+)";
  static const graphQuaHan = "Quá hạn";
  static String graphQuaHan2(Object? p0) => "${p0} (Quá hạn)";
  static const graphReset = "Reset";
  static const graphSoCongViec = "Số công việc";
  static String graphSoDoLienKet(Object? p0) => "Sơ đồ liên kết · ${p0}";
  static const graphSoDoLienKetCongViec = "Sơ đồ liên kết công việc";
  static const graphTaiLaiDuLieuDoThi = "Tải lại dữ liệu đồ thị";
  static const graphTaoCongViecDauTien = "Tạo công việc đầu tiên";
  static const graphTask = "TASK";
  static String graphTaskCount(Object? p0) => "${p0} task";
  static const graphTatCa = "Tất cả";
  static const graphThanhVien = "Thành viên";
  static const graphThanhVienMembers = "THÀNH VIÊN (MEMBERS)";
  static const graphThuDoiTuKhoaTimKiemHoac =
      "Thử đổi từ khoá tìm kiếm hoặc xoá bộ lọc trạng thái để xem toàn bộ sơ đồ.";
  static const graphThuNho = "Thu nhỏ (-)";
  static const graphThuocGiaoCho = "Thuộc / Giao cho";
  static const graphTienDo = "Tiến độ";
  static const graphTimTopicTaskThanhVien = "Tìm topic, task, thành viên...";
  static const graphTopic = "TOPIC";
  static const graphTrangThai = "Trạng thái";
  static const graphVuaKhungHinh0 = "Vừa khung hình (0)";
  static const graphXemTrongKanbanBoard = "Xem trong Kanban Board";
  static const graphXoaBoLoc = "Xoá bộ lọc";
  static const month10Short = "Oct";
  static const month11Short = "Nov";
  static const month12Short = "Dec";
  static const month1Short = "Jan";
  static const month2Short = "Feb";
  static const month3Short = "Mar";
  static const month4Short = "Apr";
  static const month5Short = "May";
  static const month6Short = "Jun";
  static const month7Short = "Jul";
  static const month8Short = "Aug";
  static const month9Short = "Sep";
  static const navigationBoard = "Board";
  static const navigationCalendar = "Calendar";
  static const navigationDashboard = "Dashboard";
  static const navigationGantt = "Gantt";
  static const navigationJoinWorkspace = "Tham gia workspace";
  static const navigationList = "List";
  static const navigationMyTasks = "My tasks";
  static const navigationRepositories = "Repositories";
  static const navigationWorkspace = "Workspace";
  static const priorityHigh = "Cao";
  static const profileCacThietBiCanDangNhapLai =
      "Các thiết bị cần đăng nhập lại để tiếp tục.";
  static const profileCongViecCuaToi = "Công việc của tôi";
  static const profileCongViecDangTheoDoi = "Công việc đang theo dõi";
  static const profileDaLuuTenHienThiMoi = "Đã lưu tên hiển thị mới.";
  static const profileDangNhapBangGoogle = "Đăng nhập bằng Google";
  static const profileDangXuat = "Đăng xuất?";
  static const profileDangXuatMoiThietBi = "Đăng xuất mọi thiết bị?";
  static const profileDangXuatTrenTatCaThietBi =
      "Đăng xuất trên tất cả thiết bị";
  static const profileDoiWorkspace = "Đổi workspace";
  static const profileEmailVaAnhDaiDienDuocDong =
      "Email và ảnh đại diện được đồng bộ từ Google.";
  static const profileExpectedObjectFromGetUsersMe =
      "Expected object from GET /users/me";
  static const profileExpectedObjectFromPatchUsersMe =
      "Expected object from PATCH /users/me";
  static const profileLuuHoSo = "Lưu hồ sơ";
  static const profileQuanLyPhienDangNhap = "Quản lý phiên đăng nhập";
  static String profileTaskDuocGiaoTaskQuaHan(Object? p0, Object? p1) =>
      "${p0} task được giao · ${p1} task quá hạn";
  static const profileTenHienThi = "Tên hiển thị *";
  static const profileTenHienThiPhaiTu1Den =
      "Tên hiển thị phải từ 1 đến 100 ký tự.";
  static const profileXemMyTasks = "Xem My tasks";
  static const pwaDescription =
      "Nền tảng quản lý sprint, theo dõi công việc và kiểm duyệt GitHub PR.";
  static const reviewChonNguoiDuyet = "Chọn người duyệt task";
  static const reviewMoTaChonNguoiDuyet =
      "Thành viên được chọn có thể duyệt bài nộp và xử lý yêu cầu mở lại (trừ task do chính họ thực hiện).";
  static String reviewNguoiDuyet(Object? p0) => "Người duyệt · ${p0}";
  static const roleWorkspaceMember = "Workspace Member";
  static const roleWorkspaceOwner = "Workspace Owner";
  static const statusCompleted = "Completed";
  static const statusDone = "Done";
  static const statusInProgress = "In Progress";
  static const statusInReview = "In Review";
  static const statusTodo = "To Do";
  static const taskReviewsBanLaNguoiThucHienChoWorkspace =
      "Bạn là người thực hiện. Chờ Workspace Owner kiểm tra và duyệt.";
  static const taskReviewsBangChungAnhNopBai = "Bằng chứng ảnh nộp bài";
  static String taskReviewsDaGhiNhanKetQuaReview(Object? p0) =>
      "Đã ghi nhận kết quả review: ${p0}";
  static const taskReviewsDangTaiBanNop = "Đang tải bản nộp...";
  static const taskReviewsDayLaBanNopLichSuCac =
      "Đây là bản nộp lịch sử. Các quyết định mới phải dùng bản nộp hiện hành.";
  static String taskReviewsDeadline(Object? p0) => "Deadline · ${p0}";
  static const taskReviewsDongYHoanThanhCongViec =
      "Đồng ý hoàn thành công việc.";
  static const taskReviewsDuyetHoanThanh = "Duyệt hoàn thành";
  static const taskReviewsExpectedJsonObject = "Expected JSON object.";
  static const taskReviewsExpectedReviewsItemsList =
      "Expected reviews items list.";
  static String taskReviewsGithubPullRequest(
    Object? p0,
    Object? p1,
    Object? p2,
  ) => "GitHub Pull Request #${p0} (${p1}) · ${p2}";
  static const taskReviewsGuiNhanXet = "Gửi nhận xét";
  static const taskReviewsInvalidPullRequestEvidence =
      "Invalid pull_request evidence.";
  static const taskReviewsInvalidPullRequestGithubMetadata =
      "Invalid pull_request github metadata.";
  static const taskReviewsInvalidSnapshotDescription =
      "Invalid snapshot description.";
  static const taskReviewsInvalidTaskreviewPayload =
      "Invalid TaskReview payload.";
  static const taskReviewsKhongCoMinhChungTrongBanNop =
      "Không có minh chứng trong bản nộp này.";
  static const taskReviewsLyDoGhiChu = "Lý do / Ghi chú *";
  static const taskReviewsMinhChung = "Minh chứng";
  static const taskReviewsMissingAssetidInImageEvidence =
      "Missing assetId in image evidence.";
  static const taskReviewsMissingUrlInLinkEvidence =
      "Missing url in link evidence.";
  static const taskReviewsMoLink = "Mở Link";
  static const taskReviewsMoPr = "Mở PR";
  static const taskReviewsMoTa = "Mô tả";
  static String taskReviewsNguoiThucHien(Object? p0) =>
      "Người thực hiện · ${p0}";
  static const taskReviewsNhanXet = "Nhận xét";
  static const taskReviewsNhapTienDo099VaLy =
      "Nhập tiến độ 0–99% và lý do yêu cầu sửa.";
  static const taskReviewsNhatKyDanhGia = "Nhật ký đánh giá";
  static const taskReviewsPheDuyetHoanThanh = "Phê duyệt (Hoàn thành)";
  static const taskReviewsTaskDaHoanThanhBanNopDuoc =
      "Task đã hoàn thành. Bản nộp được giữ nguyên để xem lại.";
  static String taskReviewsTienDo(Object? p0) => "Tiến độ · ${p0}%";
  static const taskReviewsTienDoSauKhiTraVe0 = "Tiến độ sau khi trả về (0–99%)";
  static const taskReviewsTraTaskVeInProgressVaGhi =
      "Trả task về In Progress và ghi rõ phần cần hoàn thiện.";
  static String taskReviewsUnknownEvidenceType(Object? p0) =>
      "Unknown evidence type: ${p0}";
  static String taskReviewsUnknownReviewVerdict(Object? p0) =>
      "Unknown review verdict: ${p0}";
  static const taskReviewsVeChiTietTask = "Về chi tiết task";
  static const taskReviewsVuiLongDinhKemItNhat1 =
      "Vui lòng đính kèm ít nhất 1 bằng chứng (GitHub PR, liên kết HTTPS hoặc ảnh kết quả).";
  static const taskReviewsVuiLongNhapNhanXetDanhGia =
      "Vui lòng nhập nhận xét đánh giá cho lần review này.";
  static const taskReviewsVuiLongNhapTomTatNoiDung =
      "Vui lòng nhập tóm tắt nội dung nộp bài.";
  static const taskReviewsYeuCauChinhSua = "Yêu cầu chỉnh sửa";
  static const taskReviewsYeuCauSua = "Yêu cầu sửa";
  static const taskUpdatesBatDauThucHien = "Bắt đầu thực hiện";
  static String taskUpdatesBoi(Object? p0) => "bởi ${p0}";
  static const taskUpdatesCapNhatNguoiThucHien = "Cập nhật người thực hiện";
  static const taskUpdatesCapNhatTienDo = "Cập nhật tiến độ";
  static const taskUpdatesChinhSuaNoiDung = "Chỉnh sửa nội dung";
  static const taskUpdatesDaHuyYeuCau = "Đã hủy yêu cầu";
  static const taskUpdatesDaPheDuyetHoanThanh = "Đã phê duyệt hoàn thành";
  static const taskUpdatesDiChuyenViTriTopic = "Di chuyển vị trí / Topic";
  static const taskUpdatesDocSnapshot = "Đọc Snapshot →";
  static const taskUpdatesExpectedUpdatesItemsList =
      "Expected updates items list.";
  static const taskUpdatesInvalidTaskupdatePayload =
      "Invalid TaskUpdate payload.";
  static const taskUpdatesKhoiTaoTask = "Khởi tạo task";
  static const taskUpdatesMoLaiCongViec = "Mở lại công việc";
  static const taskUpdatesNhanXetReview = "Nhận xét Review";
  static const taskUpdatesNopBaiChoReview = "Nộp bài chờ Review";
  static const taskUpdatesRutReview = "Rút review";
  static const taskUpdatesTuChoiMoLai = "Từ chối mở lại";
  static String taskUpdatesUnknownUpdateType(Object? p0) =>
      "Unknown update_type: ${p0}";
  static const taskUpdatesYeuCauChinhSuaLai = "Yêu cầu chỉnh sửa lại";
  static const taskUpdatesYeuCauMoLai = "Yêu cầu mở lại";
  static String tasksAnhSanSangDinhKem(Object? p0) =>
      "${p0} ảnh sẵn sàng đính kèm";
  static const tasksBanDangCoBanNhapTieuDe =
      "Bạn đang có bản nháp tiêu đề/mô tả chưa lưu. Bạn có chắc muốn đóng chi tiết task không?";
  static const tasksBanNopChoDuyet = "Bản nộp chờ duyệt";
  static String tasksBatDau(Object? p0) => "Bắt đầu · ${p0}";
  static const tasksBatDauStart = "Bắt đầu (Start)";
  static String tasksBatDauThucHien(Object? p0) => "Bắt đầu thực hiện ${p0}";
  static const tasksBoLoc = "Bộ lọc";
  static const tasksBoLocQuaHan = "Bỏ lọc quá hạn";
  static const tasksBoNhapDong = "Bỏ nháp & Đóng";
  static const tasksBoQua = "Bỏ qua";
  static String tasksBoQua2(Object? p0) => "${p0} bỏ qua";
  static String tasksBoQuaDong(Object? p0) => "Bỏ qua ${p0} dòng?";
  static String tasksBoQuaDongVaXemTruoc(Object? p0) =>
      "Bỏ qua ${p0} dòng và xem trước";
  static const tasksBoQuaVaTiepTuc = "Bỏ qua và tiếp tục";
  static const tasksBoThayDoiChuaLuu = "Bỏ thay đổi chưa lưu?";
  static const tasksCacDongLoiHoacTrungSeDuoc =
      "Các dòng lỗi hoặc trùng sẽ được ghi trong báo cáo. Chỉ tạo task từ các dòng hợp lệ.";
  static const tasksCanChinhSua = "Cần chỉnh sửa";
  static const tasksCanDanhSachTasksCoTu1 =
      "Cần danh sách tasks có từ 1 đến 1000 dòng.";
  static const tasksCanLam = "Cần làm";
  static const tasksCapNhatCongViec = "Cập nhật công việc";
  static const tasksCapNhatNguoiLam = "Cập nhật Người làm";
  static const tasksCapNhatSeDuocGhiVaoNhat =
      "Cập nhật sẽ được ghi vào nhật ký. Đạt 100% rồi thêm minh chứng để gửi Owner duyệt.";
  static const tasksCapNhatTienDo = "Cập nhật tiến độ (%)";
  static const tasksChenAnhVaoMoTa = "Chèn ảnh vào mô tả";
  static const tasksChiCacDongChuaTaoThanhCong =
      "Chỉ các dòng chưa tạo thành công sẽ được gửi lại. Giữ nguyên mã dòng để tránh tạo trùng.";
  static const tasksChiHoTroXlsxHoacJson = "Chỉ hỗ trợ .xlsx hoặc .json.";
  static const tasksChiNguoiDuocGiaoMoiCoThe =
      "Chỉ người được giao mới có thể cập nhật tiến độ khi task đang thực hiện.";
  static const tasksChiaSeLinkTask = "Chia sẻ link task";
  static const tasksChinhSua = "Chỉnh sửa";
  static String tasksChoDuyet(Object? p0, Object? p1, Object? p2) =>
      "Chờ duyệt · ${p0} ${p1}%\n${p2}";
  static const tasksChoReview = "Chờ Review";
  static const tasksChoReview2 = "Chờ review";
  static const tasksChon = "Chọn";
  static const tasksChonExcelXlsx = "Chọn Excel (.xlsx)";
  static const tasksChonFileExcelHoacJson = "Chọn file Excel hoặc JSON";
  static const tasksChonHoacTaoLabelPhanCachBang =
      "Ví dụ: #auth #dev (ngăn bằng dấu cách)";
  static const tasksChonJsonJson = "Chọn JSON (.json)";
  static const tasksChonMotMucDeXemChiTiet = "Chọn một mục để xem chi tiết";
  static const tasksChonNgay = "Chọn ngày";
  static const tasksChonTep = "Chọn tệp";
  static const tasksChonThanhVien = "Chọn thành viên";
  static const tasksChuaCoBanGhiLichSuNao = "Chưa có bản ghi lịch sử nào.";
  static const tasksChuaCoCongViec = "Chưa có công việc";
  static const tasksChuaCoKetQuaXuLy = "Chưa có kết quả xử lý.";
  static const tasksChuaCoLienKetHoacPrNao = "Chưa có liên kết hoặc PR nào.";
  static const tasksChuaCoLoImport = "Chưa có lô import.";
  static const tasksChuaCoMoTaChiTietCho =
      "Chưa có mô tả chi tiết cho công việc này.";
  static const tasksChuaCoTopic = "Chưa có topic";
  static String tasksChuaDoc(Object? p0) => "${p0} chưa đọc";
  static const tasksChuaPhanCong = "Chưa phân công";
  static const tasksChuaTao = "Chưa tạo";
  static const tasksChuanBiNopReview = "Chuẩn bị nộp review";
  static const tasksChuyenDoiTrangThaiNayCanThuc =
      "Chuyển đổi trạng thái này cần thực hiện đúng quy trình Nộp bài / Review trong chi tiết công việc.";
  static String tasksCongViecNgay(Object? p0) => "Công việc ngày ${p0}";
  static const tasksDaDuyetHoanThanh = "Đã duyệt hoàn thành";
  static const tasksDaLuuTienDoVaNhatKy = "Đã lưu tiến độ và nhật ký hoạt động";
  static const tasksDaMoLai = "Đã mở lại";
  static const tasksDaQuaDeadline = "Đã quá deadline";
  static const tasksDaRutReview = "Đã rút review";
  static const tasksDaSaoChepLienKet = "Đã sao chép liên kết";
  static const tasksDaTao = "Đã tạo";
  static String tasksDaTao2(Object? p0) => "${p0} đã tạo";
  static String tasksDaTaoBoQuaChuaTao(Object? p0, Object? p1, Object? p2) =>
      "${p0} đã tạo · ${p1} bỏ qua · ${p2} chưa tạo";
  static String tasksDaTaoBoQuaChuaTao2(
    Object? p0,
    Object? p1,
    Object? p2,
    Object? p3,
    Object? p4,
  ) => "${p0} · ${p1} đã tạo · ${p2} bỏ qua · ${p3} chưa tạo\n${p4}";
  static String tasksDaXuLy(Object? p0) => "Đã xử lý · ${p0}";
  static const tasksDangTaiChiTietCongViec = "Đang tải chi tiết công việc...";
  static const tasksDangTaiDanhSachThanhVienWorkspace =
      "Đang tải danh sách thành viên Workspace...";
  static const tasksDangTaoTaskGiuTrangNayMo =
      "Đang tạo task. Giữ trang này mở để theo dõi kết quả.";
  static const tasksDanhDauDaDoc = "Đánh dấu đã đọc";
  static const tasksDeadlineKhongHopLe = "Deadline không hợp lệ";
  static const tasksDeadlineKhongTheTruocThoiDiemHien =
      "⚠️ Deadline không thể trước thời điểm hiện tại.";
  static const tasksDinhDangNgay = "Định dạng ngày";
  static const tasksDinhKemAnhMinhChung = "Đính kèm ảnh minh chứng";
  static const tasksDoiTenTopic = "Đổi tên Topic";
  static String tasksDong(Object? p0, Object? p1) => "${p0} · ${p1} dòng";
  static const tasksDuLieuExcelQuaLon = "Dữ liệu Excel quá lớn.";
  static const tasksDuocGiaoCongViec = "Được giao công việc";
  static const tasksDuyetMoLai = "Duyệt mở lại";
  static const tasksEmailChuaThuocWorkspace = "Email chưa thuộc workspace";
  static const tasksExpectedItemsListInTaskPage =
      "Expected items list in task page.";
  static const tasksExpectedTaskJsonObject = "Expected Task JSON object.";
  static String tasksFormatted(Object? p0) => "@${p0}";
  static String tasksFormatted10(Object? p0, Object? p1, Object? p2) =>
      "${p0}\n${p1} · ${p2}";
  static String tasksFormatted11(Object? p0, Object? p1) => "${p0} (${p1})";
  static String tasksFormatted2(Object? p0, Object? p1) => "${p0} – ${p1}";
  static const tasksFormatted3 = "·";
  static String tasksFormatted4(Object? p0, Object? p1) => "  ${p0} · ${p1}";
  static String tasksFormatted5(Object? p0, Object? p1, Object? p2) =>
      "${p0} · ${p1} – ${p2}";
  static String tasksFormatted6(Object? p0, Object? p1, Object? p2) =>
      "${p0} · ${p1} · ${p2}";
  static String tasksFormatted7(Object? p0, Object? p1) => "${p0}% → ${p1}%";
  static String tasksFormatted8(Object? p0, Object? p1) => "${p0}% · ${p1}";
  static String tasksFormatted9(Object? p0, Object? p1) => "${p0} · ${p1}%";
  static const tasksGhepDuLieu = "Ghép dữ liệu";
  static const tasksGhepLaiCot = "Ghép lại cột";
  static const tasksGhiChuBatDauCongViecVi =
      "Ghi chú bắt đầu công việc (ví dụ: Khởi tạo nhánh feature...)";
  static const tasksGhiChuGiaiDoan = "Ghi chú giai đoạn";
  static const tasksGhiChuGiaiDoan2 = "Ghi chú giai đoạn *";
  static const tasksGiaTriTu0Den100Luu =
      "Giá trị từ 0 đến 100. Lưu tiến độ không tự chuyển task sang Done.";
  static const tasksGiamTienDo = "Giảm tiến độ";
  static String tasksHayChonTep(Object? p0) => "Hãy chọn tệp ${p0}.";
  static const tasksHayLuuTienDo100TruocKhi =
      "Hãy lưu tiến độ 100% trước khi nộp review.";
  static const tasksHoanThanh = "Hoàn thành";
  static const tasksHomNay = "Hôm nay";
  static String tasksHopLe(Object? p0) => "${p0} hợp lệ";
  static const tasksHopLe2 = "Hợp lệ";
  static const tasksHttps = "https://...";
  static const tasksHuongDanBatDauLamViecCung =
      "Hướng dẫn bắt đầu làm việc cùng nhóm.";
  static const tasksHuyYeuCau = "Hủy yêu cầu";
  static const tasksHuyYeuCauNayVaGiuNguyen =
      "Hủy yêu cầu này và giữ nguyên trạng thái Done?";
  static String tasksImp(Object? p0, Object? p1) => "IMP-${p0} · ${p1}";
  static const tasksImportFileMoi = "Import file mới";
  static const tasksInReview100GiuNguyenMinhChung =
      "In Review · 100% · Giữ nguyên minh chứng đã nộp";
  static const tasksInvalidTaskPayloadFromBackend =
      "Invalid Task payload from backend.";
  static String tasksJsonSaiODongCot(Object? p0, Object? p1) =>
      "JSON sai ở dòng ${p0}, cột ${p1}.";
  static const tasksKetQuaDuyetVaYeuCauDa =
      "Kết quả duyệt và yêu cầu đã được xử lý.";
  static const tasksKetQuaImport = "Kết quả import";
  static const tasksKhan = "Khẩn";
  static const tasksKhongCoCongViecTrongMucNay =
      "Không có công việc trong mục này.";
  static const tasksKhongCoCongViecTrongNgayNay =
      "Không có công việc trong ngày này.";
  static const tasksKhongCoDongDuLieuTrongFile =
      "Không có dòng dữ liệu trong file.";
  static const tasksKhongCoThongBaoTrongMucNay =
      "Không có thông báo trong mục này.";
  static const tasksKhongDocDuocTepKiemTraDinh =
      "Không đọc được tệp. Kiểm tra định dạng và thử lại.";
  static const tasksKhongLuuDuocKetQuaImportHay =
      "Không lưu được kết quả import. Hãy thử lại với cùng lô này.";
  static const tasksKhongTaiDuocThongBao = "Không tải được thông báo.";
  static const tasksKhongTimThayCongViec = "Không tìm thấy công việc";
  static const tasksKiemTra = "Kiểm tra";
  static const tasksKiemTraDuLieu = "Kiểm tra dữ liệu";
  static const tasksKiemTraTieuDe = "Kiểm tra tiêu đề";
  static String tasksLabelQuaDai(Object? p0) =>
      "Mỗi label không được vượt quá ${p0} ký tự.";
  static String tasksLabelQuaGioiHan(Object? p0) =>
      "Tối đa ${p0} label cho mỗi công việc.";
  static const tasksLichCongViec = "Lịch công việc";
  static String tasksLichSuCapNhatTienDoStage(Object? p0) =>
      "Lịch sử cập nhật tiến độ (Stage Logs · ${p0}):";
  static const tasksLichSuImport = "Lịch sử import";
  static String tasksLoImp(Object? p0, Object? p1) => "Lô IMP-${p0} · ${p1}";
  static const tasksLocTheoTrangThai = "Lọc theo trạng thái";
  static const tasksLoi = "Lỗi";
  static const tasksLuu100RoiThemMinhChungVa =
      "Lưu 100% rồi thêm minh chứng và nộp review. Task chỉ chuyển Done khi Owner duyệt.";
  static const tasksLuuNguoiLam = "Lưu người làm";
  static String tasksLuuTienDo(Object? p0) => "Lưu tiến độ (${p0}%)";
  static const tasksLuuTienDo2 = "Lưu tiến độ";
  static const tasksMa = "Mã";
  static const tasksMaNgoai = "Mã ngoài";
  static const tasksMaNgoaiHoacTopicQuaDai = "Mã ngoài hoặc topic quá dài";
  static const tasksMauBangExcel = "Mẫu bảng Excel";
  static const tasksMauTasksJson = "Mẫu tasks[] JSON";
  static const tasksMinhChungDaNop = "Minh chứng đã nộp";
  static const tasksMoBanNopDeDuyet = "Mở bản nộp để duyệt";
  static String tasksMoLai(Object? p0) => "Mở lại · ${p0}";
  static const tasksMoLaiTrucTiep = "Mở lại trực tiếp";
  static const tasksMoTaChiTiet = "Mô tả chi tiết";
  static const tasksMoTrangCapNhatTienDo = "Mở trang cập nhật tiến độ (%)";
  static const tasksMoiLabel = "Mọi label";
  static const tasksMoiLoNhap = "Mọi lô nhập";
  static const tasksMoiNguoi = "Mọi người";
  static const tasksMoiStatus = "Mọi status";
  static const tasksMoiTaskPhaiLaMotDoiTuong =
      "Mỗi task phải là một đối tượng.";
  static const tasksMoiTopic = "Mọi topic";
  static const tasksMoiUuTien = "Mọi ưu tiên";
  static const tasksNgay = "Ngày";
  static const tasksNgayBatDau = "Ngày bắt đầu";
  static const tasksNgayBatDauPhaiTruocDeadline =
      "Ngày bắt đầu phải trước deadline.";
  static const tasksNgayCanDangDdMmYyyyHoac =
      "Ngày cần dạng DD/MM/YYYY hoặc YYYY-MM-DD";
  static String tasksNgayCanDungDinhDang(Object? p0) =>
      "Ngày cần đúng định dạng ${p0}.";
  static const tasksNgayKhongHopLe = "Ngày không hợp lệ";
  static const tasksNgayTheoDdMmYyyyHoacYyyy =
      "Ngày theo DD/MM/YYYY hoặc YYYY-MM-DD. Nếu thiếu deadline, mặc định cộng 3 ngày. Topic chưa có sẽ được tạo.";
  static const tasksNguoiGiao = "Người giao";
  static const tasksNguoiLam = "Người làm";
  static const tasksNguoiThucHien = "Người thực hiện";
  static const tasksNhacDenThanhVien = "Nhắc đến thành viên";
  static const tasksNhanXetMoi = "Nhận xét mới";
  static const tasksNhapGhiChuVaThemMinhChung =
      "Nhập ghi chú và thêm minh chứng trước khi nộp review.";
  static const tasksNhapMucTieuYeuCauVaTieu =
      "Nhập mục tiêu, yêu cầu và tiêu chí hoàn thành...";
  static const tasksNhapSoNguyen0100 = "Nhập số nguyên 0–100";
  static const tasksNhapSoNguyenTu0Den100 = "Nhập số nguyên từ 0 đến 100";
  static const tasksNhapSoNguyenTu0Den99 = "Nhập số nguyên từ 0 đến 99.";
  static const tasksNhapTienDoHopLeVaGhi =
      "Nhập tiến độ hợp lệ và ghi chú giai đoạn.";
  static const tasksNhapTieuDeCongViec = "Nhập tiêu đề công việc";
  static const tasksNhatKyHoatDong = "Nhật ký hoạt động";
  static const tasksNopReview = "Nộp review";
  static const tasksOwnerTaoMoiHangLoatTaskVao =
      "Owner tạo mới hàng loạt task vào workspace. Không ghi đè task hiện có.";
  static String tasksQuaHan(Object? p0) => "${p0} quá hạn";
  static const tasksQuaHan2 = "Quá hạn · ";
  static const tasksSapToi = "Sắp tới";
  static const tasksSapXep = "Sắp xếp";
  static const tasksSapXepDeadlineGanNhat = "Deadline gần nhất";
  static const tasksSapXepDeadlineXaNhat = "Deadline xa nhất";
  static const tasksSapXepMaTask = "Mã task (A → Z)";
  static const tasksSapXepThuCong = "Thứ tự thủ công";
  static const tasksSapXepTienDoCao = "Tiến độ cao → thấp";
  static const tasksSapXepUuTienCao = "Ưu tiên cao → thấp";
  static const tasksSau = "Sau";
  static const tasksSheetDuLieu = "Sheet dữ liệu";
  static const tasksSheetTasksTenViecTopicNguoiLam =
      "Sheet Tasks\nTên việc · Topic · Người làm · Ưu tiên · Bắt đầu · Deadline · Label · Trạng thái · Tiến độ · Mã ngoài\n\nDùng email của thành viên trong workspace. Ngày theo YYYY-MM-DD hoặc DD/MM/YYYY.";
  static const tasksSuaNoiDung = "Sửa nội dung";
  static const tasksTaiBaoCaoCsv = "Tải báo cáo CSV";
  static const tasksTaiLaiLichSu = "Tải lại lịch sử";
  static const tasksTaiLaiLichSuImport = "Tải lại lịch sử import";
  static const tasksTaiLaiTopicVaThanhVien = "Tải lại topic và thành viên";
  static const tasksTaiMauExcel = "Tải mẫu Excel";
  static const tasksTaiMauJson = "Tải mẫu JSON";
  static const tasksTangTienDo = "Tăng tiến độ";
  static const tasksTaoTask = "Tạo task";
  static String tasksTaoTask2(Object? p0) => "Tạo ${p0} task";
  static const tasksTaoTaskDauTien = "Tạo task đầu tiên";
  static String tasksTask(Object? p0, Object? p1) => "${p0} task · ${p1}%";
  static String tasksTaskChoReviewXemDuMinhChung(Object? p0) =>
      "${p0} task chờ review. Xem đủ minh chứng trước khi duyệt.";
  static const tasksTaskMoi = "Task mới";
  static String tasksTaskTienDo(Object? p0, Object? p1) =>
      "${p0} task · Tiến độ ${p1}%";
  static const tasksTaskVanGiuDoneChoDenKhi =
      "Task vẫn giữ Done cho đến khi Owner duyệt yêu cầu.";
  static String tasksTatCa(Object? p0) => "Tất cả · ${p0}";
  static const tasksTatCaCongViec = "Tất cả công việc";
  static const tasksTenViec = "Tên việc";
  static String tasksThang(Object? p0, Object? p1) => "Tháng ${p0}/${p1}";
  static const tasksThang2 = "Tháng";
  static String tasksThangNam(Object? p0, Object? p1) =>
      "Tháng ${p0} năm ${p1}";
  static const tasksThanhVienMoiThamGia = "Thành viên mới tham gia";
  static const tasksThap = "Thấp";
  static const tasksThemLienKetPr = "Thêm liên kết / PR";
  static const tasksThemMinhChungVaNopReview = "Thêm minh chứng và nộp review";
  static const tasksThemTask = "Thêm task";
  static const tasksTheoNgayBatDauVaDeadlineGio =
      "Theo ngày bắt đầu và deadline · Giờ Việt Nam (UTC+7)";
  static const tasksThongTinRoRangGiupCaNhom =
      "Thông tin rõ ràng giúp cả nhóm theo dõi công việc dễ hơn.";
  static const tasksThuLaiCacDongThatBai = "Thử lại các dòng thất bại?";
  static const tasksThuLaiDongLoi = "Thử lại dòng lỗi";
  static String tasksThuLaiDongLoi2(Object? p0) => "Thử lại ${p0} dòng lỗi";
  static const tasksTienDo = "Tiến độ (%)";
  static const tasksTienDoCongViec = "Tiến độ công việc";
  static const tasksTienDoMoi = "Tiến độ mới";
  static const tasksTienDoSauKhiChuyen099 = "Tiến độ sau khi chuyển (0–99%)";
  static const tasksTieuDe = "Tiêu đề *";
  static const tasksTieuDe2 = "Tiêu đề";
  static const tasksTieuDeCongViec = "Tiêu đề công việc";
  static const tasksTieuDeCongViecPhaiTu1 =
      "Tiêu đề công việc phải từ 1 đến 200 ký tự.";
  static const tasksTieuDeLaTruongBatBuocEmail =
      "Tiêu đề là trường bắt buộc. Email người làm phải thuộc workspace. In Review và Done cần quy trình duyệt riêng.";
  static const tasksTimCongViec = "Tìm công việc";
  static const tasksTimTheoMaHoacTieuDe = "Tìm theo mã hoặc tiêu đề";
  static const tasksTimTheoMaTaskNguoiGui = "Tìm theo mã task / người gửi";
  static const tasksToDo0HoacInProgress0 = "To Do 0% hoặc In Progress 0–99%";
  static const tasksToiDa20LabelMoiLabelToi =
      "Tối đa 20 label, mỗi label tối đa 48 ký tự";
  static String tasksTongSo(Object? p0) => "${p0} tổng số";
  static const tasksTopicMoi = "Topic mới";
  static const tasksTrungBinh = "Trung bình";
  static const tasksTrungExternalId = "Trùng external_id";
  static const tasksTruoc = "Trước";
  static const tasksTruocKhiBatDau = "Trước khi bắt đầu";
  static const tasksTuChoi = "Từ chối";
  static const tasksTuNhanDien = "Tự nhận diện";
  static const tasksTuan = "Tuần";
  static const tasksTuyChonLich = "Tùy chọn lịch";
  static String tasksUnsupportedTaskStatus(Object? p0) =>
      "Unsupported task status: \"${p0}\"";
  static const tasksUuTien = "Ưu tiên";
  static const tasksVeDanhSach = "Về danh sách";
  static const tasksVietTaiLieuOnboarding = "Viết tài liệu onboarding";
  static const tasksVuiLongNhapGhiChuGiaiDoan =
      "Vui lòng nhập ghi chú giai đoạn.";
  static const tasksVuiLongNhapLyDo = "Vui lòng nhập lý do.";
  static const tasksVuotNgangDeXemMocThoiGian =
      "Vuốt ngang để xem mốc thời gian · Chạm công việc để mở";
  static const tasksXemLaiBanDaNop = "Xem lại bản đã nộp";
  static const tasksXemLaiKetQuaCauHinhVa =
      "Xem lại kết quả, cấu hình và báo cáo từng lần tạo hàng loạt.";
  static const tasksXemMauExcel = "Xem mẫu Excel";
  static const tasksXemMauJson = "Xem mẫu JSON";
  static const tasksXemTaskDaTao = "Xem task đã tạo";
  static const tasksXemTaskVaNhatKy = "Xem task và nhật ký";
  static const tasksXemThemCongViec = "Xem thêm công việc";
  static String tasksXemThemTask(Object? p0) => "Xem thêm ${p0} task";
  static const tasksXemTienDoMinhChungLyDo =
      "Xem tiến độ, minh chứng, lý do và lịch sử trước khi ra quyết định.";
  static const tasksXemTruoc = "Xem trước";
  static const tasksXlsxJsonToiDa10MbVa =
      ".xlsx / .json · Tối đa 10 MB và 1.000 task mỗi lần";
  static const tasksXoaBoLoc = "Xóa bộ lọc";
  static String tasksYeuCauMoLaiDangChoXu(Object? p0) =>
      "${p0} yêu cầu mở lại đang chờ xử lý.";
  static const topicsBlue = "Xanh dương";
  static const topicsButter = "Butter";
  static const topicsCoral = "Coral";
  static const topicsDaLuuTopic = "Đã lưu topic";
  static const topicsGreen = "Green";
  static const topicsIndigo = "Chàm";
  static const topicsInvalidTopicPayload = "Invalid Topic payload.";
  static const topicsInvalidTopicResponse = "Invalid Topic response.";
  static const topicsInvalidTopicsItems = "Invalid topics items.";
  static const topicsInvalidTopicsPage = "Invalid topics page.";
  static const topicsLabelTrongWorkspace = "Label trong workspace";
  static const topicsLuuTopic = "Lưu topic";
  static const topicsMauHienThi = "Màu hiển thị";
  static const topicsMint = "Bạc hà";
  static const topicsNeutral = "Neutral";
  static const topicsOrange = "Cam";
  static const topicsPhienDangNhapDaThayDoi = "Phiên đăng nhập đã thay đổi.";
  static const topicsPink = "Hồng";
  static const topicsPurple = "Tím";
  static const topicsRed = "Red";
  static const topicsTaiLaiTopic = "Tải lại topic";
  static const topicsTaoTopic = "Tạo Topic";
  static const topicsTaoTopicMoi = "Tạo Topic mới";
  static const topicsTaoTopicMoi2 = "Tạo topic mới";
  static String topicsTask(Object? p0) => "${p0} task";
  static const topicsTeal = "Teal";
  static const topicsTenTopic = "Tên topic *";
  static const topicsTenTopicModuleNhomCongViec =
      "Tên Topic (Module / Nhóm công việc)";
  static const topicsTenTopicPhaiTu1Den200 =
      "Tên Topic phải từ 1 đến 200 ký tự.";
  static const topicsTenTopicPhaiTu1Den2002 =
      "Tên topic phải từ 1 đến 200 ký tự.";
  static const topicsThemLabel = "Thêm label";
  static const topicsThongTinTopic = "Thông tin topic";
  static const topicsTopicLabel = "Topic & Label";
  static const topicsViDuAuthentication = "Ví dụ Authentication";
  static const topicsViDuFrontend = "Ví dụ frontend";
  static const webDescription =
      "Planner — Nền tảng quản lý sprint, theo dõi công việc & liên kết GitHub PR.";
  static const weekday1Short = "T2";
  static const weekday2Short = "T3";
  static const weekday3Short = "T4";
  static const weekday4Short = "T5";
  static const weekday5Short = "T6";
  static const weekday6Short = "T7";
  static const weekday7Short = "CN";
  static const workspaces1ThanhVienCapNhatTienDo =
      "1. Thành viên cập nhật tiến độ.";
  static const workspaces2Dat100VaThemMinhChung =
      "2. Đạt 100% và thêm minh chứng.";
  static const workspaces3NopReviewChoWorkspaceOwner =
      "3. Nộp review cho Workspace Owner.";
  static const workspaces4OwnerDuyetDeChuyenDone =
      "4. Owner duyệt để chuyển Done.";
  static const workspacesAsiaHoChiMinhUtc7 = "Asia/Ho_Chi_Minh · UTC+7";
  static const workspacesBan = "bạn";
  static const workspacesBan2 = " · Bạn";
  static const workspacesBanDangLaWorkspaceOwnerNenHe =
      "Bạn đang là Workspace Owner nên hệ thống sẽ chặn rời khỏi cho tới khi chuyển quyền sở hữu.";
  static const workspacesBanLaWorkspaceMember = "Bạn là Workspace Member";
  static const workspacesBanLaWorkspaceOwner = "Bạn là Workspace Owner";
  static const workspacesBanSeTroThanhMemberSauKhi =
      "Bạn sẽ trở thành Member sau khi chuyển quyền.";
  static const workspacesBangKanban = "Bảng Kanban";
  static const workspacesBuoc1MoTrangCaiDatGithub =
      "Bước 1: Mở trang cài đặt GitHub App cho tổ chức/tài khoản của bạn nếu chưa cài đặt.";
  static const workspacesBuoc2NhapInstallationIdDaCap =
      "Bước 2: Nhập Installation ID đã cấp quyền để tải danh sách kho mã nguồn khả dụng.";
  static const workspacesCacBanNopCuVanGiuLich =
      "Các bản nộp cũ vẫn giữ lịch sử, nhưng các lần nộp mới sẽ không thể gắn PR từ kho này.";
  static const workspacesCaiDat = "Cài đặt";
  static const workspacesCaiDatWorkspace = "Cài đặt workspace";
  static String workspacesChaoNgayMoiTotLanh(Object? p0) =>
      "Chào ${p0}, ngày mới tốt lành";
  static const workspacesChapNhanLoiMoi = "Chấp nhận lời mời";
  static const workspacesChiWorkspaceOwnerWoMoiCoQuyen =
      "Chỉ Workspace Owner (WO) mới có quyền liên kết hoặc ngắt kết nối GitHub Repository.";
  static const workspacesChiWorkspaceOwnerWoMoiCoQuyen2 =
      "Chỉ Workspace Owner (WO) mới có quyền xem, xoay mới hoặc vô hiệu hóa mã Join Code.";
  static const workspacesChoXacNhan = "Chờ xác nhận";
  static const workspacesChonKhongGianDeTiepTucCong =
      "Chọn không gian để tiếp tục công việc cùng nhóm.";
  static const workspacesChonMotWorkspaceDeMoBangSprint =
      "Chọn một workspace để mở bảng Sprint Kanban, Bảng phân cấp hoặc quản lý GitHub Repositories.";
  static const workspacesChonRepositoryDeKetNoi = "Chọn Repository để kết nối:";
  static const workspacesChuNhat = "Chủ Nhật";
  static const workspacesChuaCoCongViecDuocGiao =
      "Chưa có công việc được giao.";
  static const workspacesChuaCoGithubRepositoryNaoDuocKet =
      "Chưa có GitHub Repository nào được kết nối";
  static const workspacesChuaCoWorkspaceNao = "Chưa có Workspace nào";
  static const workspacesChuyenNhuongQuyenSoHuuTransferOwnership =
      "Chuyển nhượng quyền sở hữu (Transfer Ownership)";
  static const workspacesChuyenQuyen = "Chuyển quyền";
  static const workspacesChuyenQuyenOwner = "Chuyển quyền Owner";
  static String workspacesChuyenQuyenOwnerCho(Object? p0) =>
      "Chuyển quyền Owner cho ${p0}?";
  static String workspacesChuyenWoCho(Object? p0) => "Chuyển WO cho ${p0}";
  static const workspacesDaChapNhan = "Đã chấp nhận";
  static const workspacesDaHetHan = "Đã hết hạn";
  static const workspacesDaLienKetVoiWorkspaceDeTu =
      "Đã liên kết với Workspace để tự động xác thực bằng chứng Pull Request khi thành viên nộp task review.";
  static const workspacesDaLuuCaiDatWorkspace = "Đã lưu cài đặt workspace";
  static const workspacesDaSaoChepJoinCode = "Đã sao chép Join Code.";
  static const workspacesDaSaoChepLienKetLoiMoi =
      "Đã sao chép liên kết lời mời.";
  static const workspacesDaTaoLoiMoiMotLan = "Đã tạo lời mời một lần";
  static const workspacesDaThuHoi = "Đã thu hồi";
  static const workspacesDanMaTokenLoiMoiMotLan =
      "Dán mã token lời mời một lần được chia sẻ bởi Workspace Owner để tham gia.";
  static const workspacesDangTaiDanhSachWorkspace =
      "Đang tải danh sách Workspace...";
  static const workspacesDangTaiWorkspace = "Đang tải workspace...";
  static const workspacesDangTatChuaCoMaHoatDong =
      "ĐANG TẮT (Chưa có mã hoạt động)";
  static const workspacesDongBoTatCa = "Đồng bộ tất cả";
  static const workspacesEmail = "Email *";
  static const workspacesExpectedItemsListInPageResponse =
      "Expected items list in page response.";
  static const workspacesGithubRepositories = "GitHub Repositories";
  static const workspacesGuiLoiMoi = "Gửi lời mời";
  static const workspacesGuiLoiMoiThamGiaWorkspaceBang =
      "Gửi lời mời tham gia workspace bằng email Google.";
  static const workspacesHayTaoWorkspaceDauTienChoNhom =
      "Hãy tạo Workspace đầu tiên cho nhóm của bạn hoặc nhập mã Join Code 10 ký tự từ Workspace Owner.";
  static String workspacesHetHan(Object? p0) => "Hết hạn ${p0}";
  static const workspacesHienChuaCoThanhVienNaoKhac =
      "Hiện chưa có thành viên nào khác trong Workspace để chuyển nhượng.";
  static const workspacesHoatDong = "Hoạt động";
  static String workspacesInstallation(Object? p0) => "Installation: ${p0}";
  static const workspacesInstallationIdViDu48291032 =
      "Installation ID (ví dụ: 48291032)";
  static const workspacesInvalidCreateinvitationResponse =
      "Invalid createInvitation response.";
  static const workspacesInvalidInvitationPayload =
      "Invalid invitation payload.";
  static const workspacesInvalidJoinCodeResponse =
      "Invalid join-code response.";
  static const workspacesInvalidNextcursorInPageResponse =
      "Invalid nextCursor in page response.";
  static const workspacesInvalidWorkspaceMemberPayload =
      "Invalid workspace member payload.";
  static const workspacesInvalidWorkspacePayload = "Invalid workspace payload.";
  static const workspacesKetNoi = "Kết nối";
  static const workspacesKetNoiGithubRepository = "Kết nối GitHub Repository";
  static const workspacesKetNoiKhoMaNguonGithubDe =
      "Kết nối kho mã nguồn GitHub để kiểm tra bằng chứng Pull Request khi thành viên nộp task review.";
  static const workspacesKetNoiRepoMoi = "Kết nối Repo Mới";
  static const workspacesKetNoiRepository = "Kết nối repository";
  static const workspacesKhiRoiKhoiWorkspaceBanSeMat =
      "Khi rời khỏi Workspace, bạn sẽ mất quyền truy cập bảng công việc và bị gỡ khỏi các task được giao.";
  static const workspacesKhongGianLamViecWorkspaces =
      "Không gian làm việc (Workspaces)";
  static const workspacesKhongTaiDuocWorkspace = "Không tải được workspace.";
  static const workspacesLienKetLoiMoiKhongHopLe =
      "Liên kết lời mời không hợp lệ hoặc đã thiếu mã xác nhận.";
  static const workspacesLoiMoiDangCho = "Lời mời đang chờ";
  static String workspacesLuuYBaoMatTokenLoiMoi(Object? p0) =>
      "Lưu ý bảo mật: Token lời mời chỉ hiển thị MỘT LẦN duy nhất tại đây (server chỉ lưu mã băm). Hãy sao chép và gửi cho ${p0}.";
  static const workspacesLuuYXoayMaMoiHoacTat =
      "Lưu ý: Xoay mã mới hoặc tắt mã chỉ chặn các lượt tham gia tiếp theo, KHÔNG tự xóa các thành viên đã tham gia trước đó.";
  static const workspacesMaJoinCode10KyTu = "Mã Join Code (10 ký tự)";
  static const workspacesMaJoinCodeGomDung10Ky =
      "Mã Join Code gồm đúng 10 ký tự chữ/số hợp lệ (không gồm I, O, 0, 1).";
  static const workspacesMaLoiMoiMotLanDaDuoc =
      "Mã lời mời một lần đã được ghi nhận an toàn trong bộ nhớ và xóa khỏi thanh địa chỉ trình duyệt.";
  static const workspacesMaThamGiaNhanhWorkspaceJoinCode =
      "Mã tham gia nhanh (Workspace Join Code)";
  static const workspacesMaThamGiaVaQuyenSoHuu = "Mã tham gia và quyền sở hữu";
  static const workspacesMaThamGiaWorkspace = "Mã tham gia workspace";
  static const workspacesMaTienToCongViecTaskPrefix =
      "Mã tiền tố công việc (Task Prefix)";
  static const workspacesMaTienToTaskTaskprefixPhaiBat =
      "Mã tiền tố task (taskPrefix) phải bắt đầu bằng chữ cái in hoa, dài 2–10 ký tự chữ/số (ví dụ: PLN, TASK).";
  static const workspacesMoCaiDatGithubAppInstallationLink =
      "Mở cài đặt GitHub App (Installation Link)";
  static const workspacesMoWorkspace = "Mở workspace";
  static const workspacesMoiThanhVien = "Mời thành viên";
  static const workspacesMuiGio = "Múi giờ";
  static String workspacesNgatKetNoi(Object? p0) => "Ngắt kết nối ${p0}?";
  static const workspacesNgatKetNoi2 = "Ngắt kết nối";
  static const workspacesNgayBatDauTuan = "Ngày bắt đầu tuần";
  static const workspacesNgayThamGia = "Ngày tham gia";
  static const workspacesNhapMaJoinCode = "Nhập mã Join Code";
  static const workspacesNhapMaJoinCode10KyTu =
      "Nhập mã Join Code 10 ký tự do Workspace Owner cung cấp.";
  static const workspacesNhapTokenLoiMoi = "Nhập token lời mời...";
  static String workspacesPrefixGithubRepos(Object? p0, Object? p1) =>
      "Prefix: #${p0} · ${p1} GitHub repos";
  static const workspacesQuyTrinhHoanThanh = "Quy trình hoàn thành";
  static String workspacesRepoId(Object? p0) => "Repo ID: ${p0}";
  static String workspacesRepository(Object? p0, Object? p1) =>
      "${p0} · ${p1} repository";
  static String workspacesRepositoryDuocLienKet(Object? p0) =>
      "${p0} repository được liên kết";
  static String workspacesRoiKhoi(Object? p0) => "Rời khỏi ${p0}?";
  static const workspacesRoiKhoi2 = "Rời khỏi";
  static const workspacesRoiKhoiWorkspace = "Rời khỏi Workspace";
  static const workspacesRoiKhoiWorkspaceNay = "Rời khỏi Workspace này";
  static const workspacesSaoChepLienKet = "Sao chép liên kết";
  static const workspacesSaoChepMa = "Sao chép mã";
  static const workspacesSauKhiChuyenNhuongBanSeTro =
      "Sau khi chuyển nhượng, bạn sẽ trở thành Workspace Member (WM).";
  static const workspacesSyncNgay = "Sync Ngay";
  static const workspacesTaiDanhSach = "Tải danh sách";
  static const workspacesTaiLaiCongViec = "Tải lại công việc";
  static const workspacesTaiLaiRepositories = "Tải lại repositories";
  static const workspacesTaiLaiThanhVien = "Tải lại thành viên";
  static const workspacesTaoKhongGianLamViecDauTien =
      "Tạo không gian làm việc đầu tiên";
  static const workspacesTaoWorkspace = "Tạo workspace";
  static const workspacesTaoWorkspace2 = "Tạo Workspace";
  static const workspacesTaoWorkspaceDauTien = "Tạo workspace đầu tiên";
  static const workspacesTaoWorkspaceDauTien2 = "Tạo Workspace đầu tiên";
  static const workspacesTaoWorkspaceMoi = "Tạo workspace mới";
  static const workspacesTaoWorkspaceMoi2 = "Tạo Workspace Mới";
  static const workspacesTaoWorkspaceThemTopicVaBatDau =
      "Tạo workspace, thêm topic và bắt đầu công việc cùng nhóm.";
  static const workspacesTatMaJoin = "Tắt mã Join";
  static const workspacesTenCongtyCom = "ten@congty.com";
  static const workspacesTenWorkspace = "Tên workspace *";
  static const workspacesTenWorkspace2 = "Tên Workspace";
  static const workspacesTenWorkspacePhaiTu1100Ky =
      "Tên Workspace phải từ 1–100 ký tự.";
  static const workspacesTenWorkspacePhaiTu1Den100 =
      "Tên workspace phải từ 1 đến 100 ký tự.";
  static const workspacesThamGiaBangMa = "Tham gia bằng mã";
  static const workspacesThamGiaBangMaHoacLoiMoi =
      "Tham gia bằng mã hoặc lời mời";
  static const workspacesThamGiaNgay = "Tham gia ngay";
  static const workspacesThamGiaWorkspaceBangMa = "Tham gia Workspace bằng mã";
  static const workspacesThanhVienCoTheXemCongViec =
      "Thành viên có thể xem công việc và cập nhật các task được giao.";
  static String workspacesThanhVienLoiMoiDangCho(Object? p0, Object? p1) =>
      "${p0} thành viên · ${p1} lời mời đang chờ";
  static const workspacesThanhVienSeMatQuyenTruyCap =
      "Thành viên sẽ mất quyền truy cập và được gỡ khỏi các task đang được giao.";
  static const workspacesThaoTacThanhVien = "Thao tác thành viên";
  static const workspacesThongTinChung = "Thông tin chung";
  static const workspacesThuHai = "Thứ Hai";
  static const workspacesThuHoi = "Thu hồi";
  static const workspacesTongQuanCacWorkspaceVaCongViec =
      "Tổng quan các workspace và công việc bạn đang theo dõi.";
  static String workspacesUnknownInvitationStatus(Object? p0) =>
      "Unknown invitation status: ${p0}";
  static const workspacesVaiTro = "Vai trò";
  static const workspacesVeDanhSachWs = "Về danh sách WS";
  static const workspacesViDuAcmeCorpDev = "Ví dụ: Acme Corp Dev";
  static const workspacesViDuPln7k9m2qx = "Ví dụ: PLN7K9M2QX";
  static const workspacesViDuPlnHoacTask210 =
      "Ví dụ: PLN hoặc TASK (2–10 ký tự in hoa)";
  static const workspacesViecDuocGiao = "Việc được giao";
  static const workspacesVuiLongNhapEmailHopLe = "Vui lòng nhập email hợp lệ.";
  static const workspacesWmMember = "WM · Member";
  static const workspacesWoOwner = "WO · Owner";
  static const workspacesWorkspaceOwnerBatBuocChuyenQuyenSo =
      "Workspace Owner bắt buộc chuyển quyền sở hữu cho một thành viên khác trước khi rời khỏi Workspace.";
  static const workspacesXacNhanLoiMoiWorkspace = "Xác nhận lời mời Workspace";
  static const workspacesXacNhanRoiKhoiKhongGianLam =
      "Xác nhận rời khỏi không gian làm việc này?";
  static String workspacesXoaKhoiWorkspace(Object? p0) =>
      "Xóa ${p0} khỏi workspace?";
  static const workspacesXoaKhoiWorkspace2 = "Xóa khỏi workspace";
  static const workspacesXoaThanhVien = "Xóa thành viên";
  static const workspacesXoayMaMoiRotate = "Xoay mã mới (Rotate)";
}
