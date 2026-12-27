import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/network/api_client.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../domain/entities/invitation.dart';
import '../../domain/entities/workspace.dart';
import '../../domain/entities/workspace_member.dart';
import '../dtos/invitation_dto.dart';
import '../dtos/workspace_dto.dart';

final class WorkspaceRemoteDataSource {
  const WorkspaceRemoteDataSource(this._api);

  final ApiClient _api;

  Map<String, Object?> _expectObject(Object? raw) {
    if (raw is! Map) {
      throw const FormatException(AppStrings.taskReviewsExpectedJsonObject);
    }
    return Map<String, Object?>.from(raw);
  }

  PageResult<T> _parsePage<T>(
    Object? raw,
    T Function(Map<String, Object?>) mapper,
  ) {
    final map = _expectObject(raw);
    final itemsRaw = map['items'];
    final nextCursor = map['nextCursor'];
    if (itemsRaw is! List) {
      throw const FormatException(
        AppStrings.workspacesExpectedItemsListInPageResponse,
      );
    }
    if (nextCursor != null && nextCursor is! String) {
      throw const FormatException(
        AppStrings.workspacesInvalidNextcursorInPageResponse,
      );
    }
    return PageResult<T>(
      items: itemsRaw
          .whereType<Map>()
          .map((item) => mapper(Map<String, Object?>.from(item)))
          .toList(growable: false),
      nextCursor: nextCursor as String?,
    );
  }

  Future<PageResult<Workspace>> listWorkspaces({
    String? cursor,
    int limit = 50,
  }) async {
    final raw = await _api.get<Object?>(
      ApiPaths.workspaces,
      queryParameters: <String, Object?>{
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    return _parsePage(raw, (item) => WorkspaceDto.fromJson(item).toEntity());
  }

  Future<Workspace> getWorkspace(String workspaceId) async {
    final raw = await _api.get<Object?>(ApiPaths.workspace(workspaceId));
    return WorkspaceDto.fromJson(_expectObject(raw)).toEntity();
  }

  Future<Workspace> createWorkspace({
    required String name,
    required String taskPrefix,
  }) async {
    final raw = await _api.post<Object?>(
      ApiPaths.workspaces,
      data: <String, Object?>{
        'name': name.trim(),
        'taskPrefix': taskPrefix.trim().toUpperCase(),
      },
    );
    return WorkspaceDto.fromJson(_expectObject(raw)).toEntity();
  }

  Future<Workspace> updateWorkspace({
    required String workspaceId,
    required String name,
    required int expectedVersion,
    String? description,
    String? timezone,
    int? weekStartsOn,
    List<String>? labels,
    List<String>? reviewerIds,
  }) async {
    final raw = await _api.patch<Object?>(
      ApiPaths.workspace(workspaceId),
      data: <String, Object?>{
        'name': name.trim(),
        'description': ?description,
        'timezone': ?timezone,
        'weekStartsOn': ?weekStartsOn,
        'labels': ?labels,
        'reviewerIds': ?reviewerIds,
        'expectedVersion': expectedVersion,
      },
    );
    return WorkspaceDto.fromJson(_expectObject(raw)).toEntity();
  }

  Future<Workspace> joinByCode(String code) async {
    final raw = await _api.post<Object?>(
      ApiPaths.joinWorkspace,
      data: <String, Object?>{'code': code.trim().toUpperCase()},
    );
    return WorkspaceDto.fromJson(_expectObject(raw)).toEntity();
  }

  Future<JoinCodeInfo> getJoinCode(String workspaceId) async {
    final raw = await _api.get<Object?>(ApiPaths.joinCode(workspaceId));
    return JoinCodeInfoDto.fromJson(_expectObject(raw));
  }

  Future<Workspace> rotateJoinCode({
    required String workspaceId,
    required int expectedVersion,
    DateTime? expiresAt,
  }) async {
    final raw = await _api.post<Object?>(
      ApiPaths.rotateJoinCode(workspaceId),
      data: <String, Object?>{
        'expectedVersion': expectedVersion,
        if (expiresAt != null) 'expiresAt': expiresAt.toUtc().toIso8601String(),
      },
    );
    return WorkspaceDto.fromJson(_expectObject(raw)).toEntity();
  }

  Future<void> clearJoinCode({
    required String workspaceId,
    required int expectedVersion,
  }) async {
    await _api.delete<Object?>(
      ApiPaths.joinCode(workspaceId),
      queryParameters: <String, Object?>{'expectedVersion': expectedVersion},
    );
  }

  Future<PageResult<WorkspaceMember>> listMembers({
    required String workspaceId,
    String? cursor,
    String? query,
    int limit = 100,
  }) async {
    final raw = await _api.get<Object?>(
      ApiPaths.members(workspaceId),
      queryParameters: <String, Object?>{
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    return _parsePage(raw, WorkspaceMemberDto.fromJson);
  }

  Future<void> removeMember({
    required String workspaceId,
    required String userId,
  }) async {
    await _api.delete<Object?>(ApiPaths.member(workspaceId, userId));
  }

  Future<void> leaveWorkspace(String workspaceId) async {
    await _api.post<Object?>(ApiPaths.leaveWorkspace(workspaceId));
  }

  Future<Workspace> transferOwnership({
    required String workspaceId,
    required String newOwnerId,
    required int expectedVersion,
  }) async {
    final raw = await _api.post<Object?>(
      ApiPaths.transferOwnership(workspaceId),
      data: <String, Object?>{
        'newOwnerId': newOwnerId,
        'expectedVersion': expectedVersion,
      },
    );
    return WorkspaceDto.fromJson(_expectObject(raw)).toEntity();
  }

  Future<PageResult<Invitation>> listInvitations({
    required String workspaceId,
    String? cursor,
    int limit = 50,
  }) async {
    final raw = await _api.get<Object?>(
      ApiPaths.invitations(workspaceId),
      queryParameters: <String, Object?>{
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    return _parsePage(raw, InvitationDto.fromJson);
  }

  Future<CreatedInvitation> createInvitation({
    required String workspaceId,
    required String email,
    int expiresInDays = 7,
  }) async {
    final raw = await _api.post<Object?>(
      ApiPaths.invitations(workspaceId),
      data: <String, Object?>{
        'email': email.trim(),
        'expiresInDays': expiresInDays,
      },
    );
    return InvitationDto.fromCreateResponse(_expectObject(raw));
  }

  Future<void> revokeInvitation({
    required String workspaceId,
    required String invitationId,
  }) async {
    await _api.delete<Object?>(ApiPaths.invitation(workspaceId, invitationId));
  }

  Future<Workspace> acceptInvitation(String token) async {
    final raw = await _api.post<Object?>(
      ApiPaths.acceptInvitation,
      data: <String, Object?>{'token': token},
    );
    return WorkspaceDto.fromJson(_expectObject(raw)).toEntity();
  }
}
