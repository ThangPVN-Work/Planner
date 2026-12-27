import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../entities/invitation.dart';
import '../entities/workspace.dart';
import '../entities/workspace_member.dart';

abstract interface class WorkspaceRepository {
  Future<Result<PageResult<Workspace>>> listWorkspaces({
    String? cursor,
    int limit = 50,
  });

  Future<Result<Workspace>> getWorkspace(String workspaceId);

  Future<Result<Workspace>> createWorkspace({
    required String name,
    required String taskPrefix,
  });

  Future<Result<Workspace>> updateWorkspace({
    required String workspaceId,
    required String name,
    required int expectedVersion,
    String? description,
    String? timezone,
    int? weekStartsOn,
    List<String>? labels,
    List<String>? reviewerIds,
  });

  Future<Result<Workspace>> joinByCode(String code);

  Future<Result<JoinCodeInfo>> getJoinCode(String workspaceId);

  Future<Result<Workspace>> rotateJoinCode({
    required String workspaceId,
    required int expectedVersion,
    DateTime? expiresAt,
  });

  Future<Result<void>> clearJoinCode({
    required String workspaceId,
    required int expectedVersion,
  });

  Future<Result<PageResult<WorkspaceMember>>> listMembers({
    required String workspaceId,
    String? cursor,
    String? query,
    int limit = 100,
  });

  Future<Result<void>> removeMember({
    required String workspaceId,
    required String userId,
  });

  Future<Result<void>> leaveWorkspace(String workspaceId);

  Future<Result<Workspace>> transferOwnership({
    required String workspaceId,
    required String newOwnerId,
    required int expectedVersion,
  });

  Future<Result<PageResult<Invitation>>> listInvitations({
    required String workspaceId,
    String? cursor,
    int limit = 50,
  });

  Future<Result<CreatedInvitation>> createInvitation({
    required String workspaceId,
    required String email,
    int expiresInDays = 7,
  });

  Future<Result<void>> revokeInvitation({
    required String workspaceId,
    required String invitationId,
  });

  Future<Result<Workspace>> acceptInvitation(String token);
}
