import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../tasks/domain/entities/planner_task.dart';
import '../entities/evidence.dart';
import '../repositories/task_review_repository.dart';

final class SubmitTaskUseCase {
  const SubmitTaskUseCase(this._repository);

  final TaskReviewRepository _repository;

  Future<Result<PlannerTask>> execute({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String summary,
    required List<Evidence> evidence,
  }) async {
    if (summary.trim().isEmpty) {
      return const Failed(
        Failure(
          FailureCodes.validationFailed,
          AppStrings.taskReviewsVuiLongNhapTomTatNoiDung,
        ),
      );
    }
    if (evidence.isEmpty) {
      return const Failed(
        Failure(
          FailureCodes.invalidEvidence,
          AppStrings.taskReviewsVuiLongDinhKemItNhat1,
        ),
      );
    }
    return _repository.submitTask(
      workspaceId: workspaceId,
      taskId: taskId,
      expectedVersion: expectedVersion,
      summary: summary.trim(),
      evidence: evidence,
    );
  }
}
