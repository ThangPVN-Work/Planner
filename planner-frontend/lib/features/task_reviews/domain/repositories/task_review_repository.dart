import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../../tasks/domain/entities/planner_task.dart';
import '../entities/evidence.dart';
import '../entities/submission_snapshot.dart';

abstract interface class TaskReviewRepository {
  Future<Result<PlannerTask>> submitTask({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String summary,
    required List<Evidence> evidence,
  });

  Future<Result<PlannerTask>> reviewSubmission({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String updateId,
    required ReviewVerdict verdict,
    required String comment,
    int? progress,
  });

  Future<Result<PageResult<TaskReview>>> listReviews({
    required String workspaceId,
    required String taskId,
    String? updateId,
    String? cursor,
    int limit = 50,
  });
}
