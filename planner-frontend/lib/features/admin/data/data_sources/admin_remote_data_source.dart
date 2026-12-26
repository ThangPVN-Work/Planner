import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/network/api_client.dart';
import '../../../auth/data/dtos/session_user_dto.dart';

final class AdminRemoteDataSource {
  const AdminRemoteDataSource(this._api);

  final ApiClient _api;

  Future<SessionUserDto> patchUserStatus({
    required String userId,
    required String status,
  }) async {
    final raw = await _api.patch<Object?>(
      ApiPaths.adminUserStatus(userId),
      data: <String, Object?>{'status': status},
    );
    if (raw is! Map) {
      throw const FormatException(
        AppStrings.adminExpectedUserObjectFromPatchStatus,
      );
    }
    return SessionUserDto.fromJson(Map<String, Object?>.from(raw));
  }
}
