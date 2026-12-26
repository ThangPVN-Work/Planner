import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../shared/domain/models/capability_set.dart';
import '../../../../shared/domain/models/user_summary.dart';

enum SystemUserRole {
  user('user'),
  admin('admin');

  const SystemUserRole(this.apiValue);
  final String apiValue;

  static SystemUserRole parse(String value) => switch (value) {
    'admin' => SystemUserRole.admin,
    'user' => SystemUserRole.user,
    _ => throw FormatException(AppStrings.authUnknownUserRole(value)),
  };
}

enum AccountStatus {
  active('active'),
  suspended('suspended');

  const AccountStatus(this.apiValue);
  final String apiValue;

  static AccountStatus parse(String value) => switch (value) {
    'active' => AccountStatus.active,
    'suspended' => AccountStatus.suspended,
    _ => throw FormatException(AppStrings.authUnknownUserStatus(value)),
  };
}

final class PlannerSession {
  PlannerSession({
    required this.id,
    required this.firebaseUid,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
    required Iterable<String> ownerWorkspaceIds,
    required Iterable<String> memberWorkspaceIds,
    this.isDemo = false,
  }) : ownerWorkspaceIds = List<String>.unmodifiable(ownerWorkspaceIds),
       memberWorkspaceIds = List<String>.unmodifiable(memberWorkspaceIds);

  final String id;
  final String firebaseUid;
  final String email;
  final String displayName;
  final SystemUserRole role;
  final AccountStatus status;
  final List<String> ownerWorkspaceIds;
  final List<String> memberWorkspaceIds;
  final bool isDemo;

  bool get isAdmin => role == SystemUserRole.admin;
  bool get isSuspended => status == AccountStatus.suspended;

  bool ownsWorkspace(String workspaceId) =>
      ownerWorkspaceIds.contains(workspaceId);

  bool isMemberOf(String workspaceId) =>
      memberWorkspaceIds.contains(workspaceId) ||
      ownerWorkspaceIds.contains(workspaceId);

  CapabilitySet capabilitiesFor(String workspaceId) => CapabilitySet(
    isWorkspaceOwner: ownsWorkspace(workspaceId),
    isWorkspaceMember: isMemberOf(workspaceId),
    isSystemAdmin: isAdmin,
  );

  UserSummary get summary =>
      UserSummary(id: id, displayName: displayName, email: email);

  PlannerSession copyWith({
    String? displayName,
    AccountStatus? status,
    Iterable<String>? ownerWorkspaceIds,
    Iterable<String>? memberWorkspaceIds,
  }) => PlannerSession(
    id: id,
    firebaseUid: firebaseUid,
    email: email,
    displayName: displayName ?? this.displayName,
    role: role,
    status: status ?? this.status,
    ownerWorkspaceIds: ownerWorkspaceIds ?? this.ownerWorkspaceIds,
    memberWorkspaceIds: memberWorkspaceIds ?? this.memberWorkspaceIds,
    isDemo: isDemo,
  );
}
