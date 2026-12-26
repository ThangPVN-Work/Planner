import '../../../../core/error/result.dart';
import '../../../auth/domain/entities/planner_session.dart';
import '../entities/admin_user.dart';

abstract interface class AdminRepository {
  Future<Result<AdminUser>> updateUserStatus({
    required String userId,
    required AccountStatus status,
  });
}
