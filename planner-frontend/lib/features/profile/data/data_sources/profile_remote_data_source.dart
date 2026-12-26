import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/network/api_client.dart';
import '../../../auth/data/dtos/session_user_dto.dart';

final class ProfileRemoteDataSource {
  const ProfileRemoteDataSource(this._api);

  final ApiClient _api;

  Future<SessionUserDto> getMe() async {
    final raw = await _api.get<Object?>(ApiPaths.currentUser);
    if (raw is! Map) {
      throw const FormatException(
        AppStrings.profileExpectedObjectFromGetUsersMe,
      );
    }
    return SessionUserDto.fromJson(Map<String, Object?>.from(raw));
  }

  Future<SessionUserDto> patchDisplayName(String displayName) async {
    final raw = await _api.patch<Object?>(
      ApiPaths.currentUser,
      data: <String, Object?>{'displayName': displayName.trim()},
    );
    if (raw is! Map) {
      throw const FormatException(
        AppStrings.profileExpectedObjectFromPatchUsersMe,
      );
    }
    return SessionUserDto.fromJson(Map<String, Object?>.from(raw));
  }
}
