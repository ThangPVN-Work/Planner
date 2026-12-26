import '../../../auth/domain/entities/planner_session.dart';

final class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
    required this.ownerWorkspaceIds,
    required this.memberWorkspaceIds,
  });

  final String id;
  final String email;
  final String displayName;
  final SystemUserRole role;
  final AccountStatus status;
  final List<String> ownerWorkspaceIds;
  final List<String> memberWorkspaceIds;

  factory UserProfile.fromSession(PlannerSession session) => UserProfile(
    id: session.id,
    email: session.email,
    displayName: session.displayName,
    role: session.role,
    status: session.status,
    ownerWorkspaceIds: session.ownerWorkspaceIds,
    memberWorkspaceIds: session.memberWorkspaceIds,
  );
}
