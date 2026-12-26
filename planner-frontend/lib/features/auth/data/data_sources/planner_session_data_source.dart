import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/network/api_client.dart';
import '../dtos/session_user_dto.dart';

final class PlannerSessionDataSource {
  const PlannerSessionDataSource(this._api);

  final ApiClient _api;

  Future<SessionUserDto> bootstrap() async {
    final raw = await _api.post<Object?>(ApiPaths.authBootstrap);
    if (raw is! Map) {
      throw const FormatException(
        AppStrings.authExpectedJsonObjectFromAuthBootstrap,
      );
    }
    return SessionUserDto.fromJson(Map<String, Object?>.from(raw));
  }

  Future<SessionUserDto> fetchMe() async {
    final raw = await _api.get<Object?>(ApiPaths.currentUser);
    if (raw is! Map) {
      throw const FormatException(AppStrings.authExpectedJsonObjectFromUsersMe);
    }
    return SessionUserDto.fromJson(Map<String, Object?>.from(raw));
  }

  Future<void> revokeSessions() async {
    await _api.post<Object?>(ApiPaths.revokeSessions);
  }
}
