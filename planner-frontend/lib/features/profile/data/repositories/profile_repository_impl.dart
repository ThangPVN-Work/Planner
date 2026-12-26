import '../../../../core/error/result.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../data_sources/profile_remote_data_source.dart';

final class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote);

  final ProfileRemoteDataSource _remote;

  @override
  Future<Result<UserProfile>> getMyProfile() async {
    try {
      final dto = await _remote.getMe();
      return Success(UserProfile.fromSession(dto.toEntity()));
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<UserProfile>> updateDisplayName(String displayName) async {
    try {
      final dto = await _remote.patchDisplayName(displayName);
      return Success(UserProfile.fromSession(dto.toEntity()));
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }
}
