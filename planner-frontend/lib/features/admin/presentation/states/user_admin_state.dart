import '../../../../core/error/failure.dart';
import '../../domain/entities/admin_user.dart';

final class UserAdminState {
  const UserAdminState({
    this.isSubmitting = false,
    this.lastUpdatedUser,
    this.failure,
  });

  final bool isSubmitting;
  final AdminUser? lastUpdatedUser;
  final Failure? failure;
}
