import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:dio/dio.dart';

import '../error/failure.dart';

abstract final class ApiErrorMapper {
  static Failure fromDio(DioException error) {
    final response = error.response;
    final statusCode = response?.statusCode;
    final correlationId = response?.headers.value('x-correlation-id');
    final retryAfterHeader = response?.headers.value('retry-after');
    final retryAfterSeconds = retryAfterHeader == null
        ? null
        : int.tryParse(retryAfterHeader);
    final retryAfter = retryAfterSeconds == null
        ? null
        : Duration(seconds: retryAfterSeconds);

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return Failure(
        FailureCodes.requestTimeout,
        AppStrings.appYeuCauQuaThoiGianPhanHoi,
        statusCode: statusCode,
        correlationId: correlationId,
      );
    }

    if (error.type == DioExceptionType.cancel) {
      return Failure(
        FailureCodes.requestCancelled,
        AppStrings.appYeuCauDaDuocHuy,
        statusCode: statusCode,
        correlationId: correlationId,
      );
    }

    final body = response?.data;
    if (body is Map) {
      final map = Map<String, Object?>.from(body);
      final code = map['code']?.toString() ?? _defaultCodeForStatus(statusCode);
      final rawMessage = map['message']?.toString();
      final fieldErrors = _extractFieldErrors(map['details']);
      return Failure(
        code,
        _friendlyMessage(code, statusCode, rawMessage, retryAfterSeconds),
        statusCode: statusCode,
        correlationId: map['correlationId']?.toString() ?? correlationId,
        retryAfter: retryAfter,
        fieldErrors: fieldErrors,
      );
    }

    if (response == null) {
      return const Failure(
        FailureCodes.networkError,
        AppStrings.appKhongTheKetNoiDenMayChu,
      );
    }

    final code = _defaultCodeForStatus(statusCode);
    return Failure(
      code,
      _friendlyMessage(code, statusCode, null, retryAfterSeconds),
      statusCode: statusCode,
      correlationId: correlationId,
      retryAfter: retryAfter,
    );
  }

  static Failure fromUnknown(Object error) {
    if (error is Failure) return error;
    if (error is DioException) return fromDio(error);
    if (error is FormatException) {
      return Failure(
        FailureCodes.invalidResponseFormat,
        AppStrings.appDuLieuPhanHoiKhongDungDinh(error.message),
      );
    }
    return const Failure(
      FailureCodes.unexpectedError,
      AppStrings.appDaXayRaLoiNgoaiDuKien,
    );
  }

  static Map<String, String> _extractFieldErrors(Object? details) {
    if (details is Map) {
      final result = <String, String>{};
      for (final entry in details.entries) {
        final key = entry.key.toString();
        final val = entry.value;
        if (val is List && val.isNotEmpty) {
          result[key] = val.first.toString();
        } else if (val != null) {
          result[key] = val.toString();
        }
      }
      return result;
    }
    return const {};
  }

  static String _defaultCodeForStatus(int? statusCode) => switch (statusCode) {
    400 => FailureCodes.validationFailed,
    401 => FailureCodes.invalidIdToken,
    403 => FailureCodes.forbidden,
    404 => FailureCodes.resourceNotFound,
    409 => FailureCodes.resourceConflict,
    413 => FailureCodes.payloadTooLarge,
    422 => FailureCodes.documentSchemaUnsupported,
    429 => FailureCodes.rateLimited,
    503 => FailureCodes.dependencyUnavailable,
    _ => FailureCodes.requestFailed,
  };

  static String _friendlyMessage(
    String code,
    int? statusCode,
    String? serverMessage,
    int? retryAfterSeconds,
  ) {
    switch (code) {
      case FailureCodes.userSuspended:
        return AppStrings.appTaiKhoanCuaBanHienDangBi;
      case FailureCodes.googleSignInRequired:
        return AppStrings.appHeThongChiHoTroDangNhap;
      case FailureCodes.recentAuthRequired:
        return AppStrings.appThaoTacBaoMatYeuCauXac;
      case FailureCodes.taskVersionConflict:
        return AppStrings.appCongViecDaDuocCapNhatBoi;
      case FailureCodes.workspaceVersionConflict:
        return AppStrings.appThongTinWorkspaceVuaThayDoiVui;
      case FailureCodes.staleSubmission:
        return AppStrings.appBanNopReviewNayKhongConLa;
      case FailureCodes.invalidTaskTransition:
        return AppStrings.appChuyenDoiTrangThaiCongViecKhong;
      case FailureCodes.ownerTransferRequired:
        return AppStrings.appWorkspaceOwnerCanChuyenQuyenSoHuu;
      case FailureCodes.documentSchemaUnsupported:
        return AppStrings.appDinhDangTaiLieuMoTaDisnotedocument;
      case FailureCodes.payloadTooLarge:
        return AppStrings.appDungLuongTaiLieuHoacTepDinh;
      case FailureCodes.installationNotAuthorized:
        return AppStrings.appChuaXacMinhDuocQuyenCaiDat;
      case FailureCodes.rateLimited:
        final wait = retryAfterSeconds != null
            ? ' sau ${retryAfterSeconds}s'
            : '';
        return AppStrings.appBanThaoTacQuaNhanhVuiLong(wait);
      case FailureCodes.resourceNotFound:
        return AppStrings.appKhongTimThayTaiNguyenHoacBan;
      case FailureCodes.forbidden:
        return serverMessage?.isNotEmpty == true
            ? serverMessage!
            : AppStrings.appBanKhongCoQuyenThucHienThao;
      default:
        if (serverMessage != null && serverMessage.trim().isNotEmpty) {
          return serverMessage.trim();
        }
        if (statusCode == 503) {
          return AppStrings.appDichVuTamThoiGianDoanVui;
        }
        return AppStrings.appKhongTheHoanTatYeuCauVui;
    }
  }
}
