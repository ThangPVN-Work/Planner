import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../domain/entities/planner_session.dart';

final class SessionUserDto {
  const SessionUserDto({
    required this.id,
    required this.firebaseUid,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
    required this.workspaceOwner,
    required this.workspaceMember,
  });

  final String id;
  final String firebaseUid;
  final String email;
  final String displayName;
  final String role;
  final String status;
  final List<String> workspaceOwner;
  final List<String> workspaceMember;

  factory SessionUserDto.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final email = json['email'];
    final displayName = json['displayName'];
    final role = json['role'];
    final status = json['status'];
    if (id is! String ||
        email is! String ||
        displayName is! String ||
        role is! String ||
        status is! String) {
      throw const FormatException(AppStrings.authInvalidSessionUserPayload);
    }
    return SessionUserDto(
      id: id,
      firebaseUid: (json['firebaseUid'] as String?) ?? '',
      email: email,
      displayName: displayName,
      role: role,
      status: status,
      workspaceOwner: _stringList(json['workspace_owner'] ?? json['ownerOf']),
      workspaceMember: _stringList(
        json['workspace_member'] ?? json['memberOf'],
      ),
    );
  }

  PlannerSession toEntity() => PlannerSession(
    id: id,
    firebaseUid: firebaseUid,
    email: email,
    displayName: displayName,
    role: SystemUserRole.parse(role),
    status: AccountStatus.parse(status),
    ownerWorkspaceIds: workspaceOwner,
    memberWorkspaceIds: workspaceMember,
  );

  static List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).toList(growable: false);
  }
}
