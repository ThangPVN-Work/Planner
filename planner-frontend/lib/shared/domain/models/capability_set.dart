import 'package:planner_frontend/core/l10n/app_strings.dart';

final class CapabilitySet {
  const CapabilitySet({
    required this.isWorkspaceOwner,
    required this.isWorkspaceMember,
    required this.isSystemAdmin,
  });

  final bool isWorkspaceOwner;
  final bool isWorkspaceMember;
  final bool isSystemAdmin;

  String get workspaceRoleLabel => isWorkspaceOwner
      ? AppStrings.roleWorkspaceOwner
      : AppStrings.roleWorkspaceMember;

  String get workspaceRoleBadge =>
      isWorkspaceOwner ? 'WO · Workspace Owner' : 'WM · Workspace Member';
}
