import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../../tasks/domain/entities/planner_task.dart';
import '../entities/task_update.dart';

abstract interface class TaskUpdateRepository {
  Future<Result<PlannerTask>> workflow(
    PlannerTask task,
    String action,
    String summary, {
    String? target,
    int? progress,
  });
  Future<Result<PlannerTask>> startTask({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String summary,
  });

  Future<Result<PlannerTask>> recordProgress({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required int progress,
    required String summary,
  });

  Future<Result<PlannerTask>> reopenTask({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required int progress,
    required String summary,
  });

  Future<Result<PageResult<TaskUpdate>>> listUpdates({
    required String workspaceId,
    required String taskId,
    String? cursor,
    int limit = 50,
  });

  Future<Result<TaskUpdate>> getUpdate({
    required String workspaceId,
    required String taskId,
    required String updateId,
  });
}
