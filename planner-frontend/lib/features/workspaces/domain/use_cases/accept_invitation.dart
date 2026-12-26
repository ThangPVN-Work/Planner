import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/workspace.dart';
import '../repositories/workspace_repository.dart';

final class AcceptInvitationUseCase {
  const AcceptInvitationUseCase(this._repository);

  final WorkspaceRepository _repository;

  Future<Result<Workspace>> execute(String rawToken) async {
    final normalized = rawToken.trim();
    if (normalized.isEmpty || normalized.length > 256) {
      return const Failed(
        Failure(
          FailureCodes.invitationUnavailable,
          AppStrings.workspacesLienKetLoiMoiKhongHopLe,
        ),
      );
    }
    return _repository.acceptInvitation(normalized);
  }
}
