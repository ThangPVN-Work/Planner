import '../../../../core/error/result.dart';
import '../entities/user_profile.dart';

abstract interface class ProfileRepository {
  Future<Result<UserProfile>> getMyProfile();
  Future<Result<UserProfile>> updateDisplayName(String displayName);
}
