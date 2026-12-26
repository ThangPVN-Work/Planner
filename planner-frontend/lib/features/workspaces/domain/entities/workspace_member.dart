import '../../../../shared/domain/models/user_summary.dart';

final class WorkspaceMember {
  const WorkspaceMember({
    required this.id,
    required this.displayName,
    required this.email,
    this.role = "member",
    this.joinedAt,
  });

  final String id;
  final String displayName;
  final String email;
  final String role;
  final DateTime? joinedAt;

  UserSummary get summary =>
      UserSummary(id: id, displayName: displayName, email: email);
}
