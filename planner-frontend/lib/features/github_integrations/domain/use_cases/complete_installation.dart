import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/connected_repository.dart';
import '../repositories/github_integration_repository.dart';

final class CompleteInstallationUseCase {
  const CompleteInstallationUseCase(this._repository);

  final GithubIntegrationRepository _repository;

  Future<Result<GithubSetupCompletion>> execute({
    required String state,
    required String installationId,
  }) async {
    if (state.trim().isEmpty || installationId.trim().isEmpty) {
      return const Failed(
        Failure(
          FailureCodes.validationFailed,
          AppStrings.githubIntegrationsThieuThamSoStateHoacInstallationidTu,
        ),
      );
    }
    return _repository.completeSetup(
      state: state.trim(),
      installationId: installationId.trim(),
    );
  }
}
