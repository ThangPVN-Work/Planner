import '../../../../core/error/result.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../domain/entities/invitation.dart';
import '../../domain/entities/workspace.dart';
import '../../domain/entities/workspace_member.dart';
import '../../domain/repositories/workspace_repository.dart';
import '../data_sources/workspace_remote_data_source.dart';

final class WorkspaceRepositoryImpl implements WorkspaceRepository {
  const WorkspaceRepositoryImpl(this._remote);

  final WorkspaceRemoteDataSource _remote;

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Success(await action());
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<PageResult<Workspace>>> listWorkspaces({
    String? cursor,
    int limit = 50,
  }) => _guard(() => _remote.listWorkspaces(cursor: cursor, limit: limit));

  @override
  Future<Result<Workspace>> getWorkspace(String workspaceId) =>
      _guard(() => _remote.getWorkspace(workspaceId));

  @override
  Future<Result<Workspace>> createWorkspace({
    required String name,
    required String taskPrefix,
  }) =>
      _guard(() => _remote.createWorkspace(name: name, taskPrefix: taskPrefix));

  @override
  Future<Result<Workspace>> updateWorkspace({
    required String workspaceId,
    required String name,
    required int expectedVersion,
    String? description,
    String? timezone,
    int? weekStartsOn,
    List<String>? labels,
    List<String>? reviewerIds,
  }) => _guard(
    () => _remote.updateWorkspace(
      workspaceId: workspaceId,
      name: name,
      description: description,
      timezone: timezone,
      weekStartsOn: weekStartsOn,
      labels: labels,
      reviewerIds: reviewerIds,
      expectedVersion: expectedVersion,
    ),
  );

  @override
  Future<Result<Workspace>> joinByCode(String code) =>
      _guard(() => _remote.joinByCode(code));

  @override
  Future<Result<JoinCodeInfo>> getJoinCode(String workspaceId) =>
      _guard(() => _remote.getJoinCode(workspaceId));

  @override
  Future<Result<Workspace>> rotateJoinCode({
    required String workspaceId,
    required int expectedVersion,
    DateTime? expiresAt,
  }) => _guard(
    () => _remote.rotateJoinCode(
      workspaceId: workspaceId,
      expectedVersion: expectedVersion,
      expiresAt: expiresAt,
    ),
  );

  @override
  Future<Result<void>> clearJoinCode({
    required String workspaceId,
    required int expectedVersion,
  }) => _guard(
    () => _remote.clearJoinCode(
      workspaceId: workspaceId,
      expectedVersion: expectedVersion,
    ),
  );

  @override
  Future<Result<PageResult<WorkspaceMember>>> listMembers({
    required String workspaceId,
    String? cursor,
    String? query,
    int limit = 100,
  }) => _guard(
    () => _remote.listMembers(
      workspaceId: workspaceId,
      cursor: cursor,
      query: query,
      limit: limit,
    ),
  );

  @override
  Future<Result<void>> removeMember({
    required String workspaceId,
    required String userId,
  }) => _guard(
    () => _remote.removeMember(workspaceId: workspaceId, userId: userId),
  );

  @override
  Future<Result<void>> leaveWorkspace(String workspaceId) =>
      _guard(() => _remote.leaveWorkspace(workspaceId));

  @override
  Future<Result<Workspace>> transferOwnership({
    required String workspaceId,
    required String newOwnerId,
    required int expectedVersion,
  }) => _guard(
    () => _remote.transferOwnership(
      workspaceId: workspaceId,
      newOwnerId: newOwnerId,
      expectedVersion: expectedVersion,
    ),
  );

  @override
  Future<Result<PageResult<Invitation>>> listInvitations({
    required String workspaceId,
    String? cursor,
    int limit = 50,
  }) => _guard(
    () => _remote.listInvitations(
      workspaceId: workspaceId,
      cursor: cursor,
      limit: limit,
    ),
  );

  @override
  Future<Result<CreatedInvitation>> createInvitation({
    required String workspaceId,
    required String email,
    int expiresInDays = 7,
  }) => _guard(
    () => _remote.createInvitation(
      workspaceId: workspaceId,
      email: email,
      expiresInDays: expiresInDays,
    ),
  );

  @override
  Future<Result<void>> revokeInvitation({
    required String workspaceId,
    required String invitationId,
  }) => _guard(
    () => _remote.revokeInvitation(
      workspaceId: workspaceId,
      invitationId: invitationId,
    ),
  );

  @override
  Future<Result<Workspace>> acceptInvitation(String token) =>
      _guard(() => _remote.acceptInvitation(token));
}
