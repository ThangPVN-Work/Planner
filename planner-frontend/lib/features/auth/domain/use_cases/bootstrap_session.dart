import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/planner_session.dart';
import '../repositories/auth_repository.dart';

final class BootstrapSessionUseCase {
  const BootstrapSessionUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<PlannerSession>> execute() async {
    final identity = _repository.currentIdentity;
    if (identity == null) {
      return const Failed(
        Failure(
          FailureCodes.authRequired,
          AppStrings.authBanCanDangNhapBangGoogleDe,
        ),
      );
    }
    return _repository.bootstrapSession();
  }
}
