import '../../../auth/domain/entities/planner_session.dart';

final class AdminUser {
  const AdminUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
  });

  final String id;
  final String email;
  final String displayName;
  final SystemUserRole role;
  final AccountStatus status;
}
