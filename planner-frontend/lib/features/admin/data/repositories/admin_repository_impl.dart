import '../../../../core/error/result.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../../auth/domain/entities/planner_session.dart';
import '../../domain/entities/admin_user.dart';
import '../../domain/repositories/admin_repository.dart';
import '../data_sources/admin_remote_data_source.dart';

final class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this._remote);

  final AdminRemoteDataSource _remote;

  @override
  Future<Result<AdminUser>> updateUserStatus({
    required String userId,
    required AccountStatus status,
  }) async {
    try {
      final dto = await _remote.patchUserStatus(
        userId: userId.trim(),
        status: status.apiValue,
      );
      final session = dto.toEntity();
      return Success(
        AdminUser(
          id: session.id,
          email: session.email,
          displayName: session.displayName,
          role: session.role,
          status: session.status,
        ),
      );
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }
}
