import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../core/error/result.dart';
import '../../../tasks/domain/entities/planner_task.dart';
import '../../../task_updates/domain/entities/task_update.dart';
import '../../../tasks/presentation/view_models/task_board_view_model.dart';
import '../../../tasks/presentation/view_models/task_tools_providers.dart';
import '../../domain/entities/submission_snapshot.dart';

typedef ReviewScreenData = ({
  PlannerTask task,
  TaskUpdate submission,
  List<TaskReview> reviews,
});
final submissionReviewViewModelProvider = Provider(
  SubmissionReviewViewModel.new,
);

class SubmissionReviewViewModel {
  SubmissionReviewViewModel(this.ref);
  final Ref ref;
  Future<Result<ReviewScreenData>> load({
    required String workspaceId,
    required String taskId,
    required String updateId,
  }) async {
    final task = await ref
        .read(taskRepositoryProvider)
        .getTask(workspaceId: workspaceId, taskId: taskId);
    if (task.isFailed) return Failed(task.failureOrNull!);
    final submission = await ref
        .read(taskUpdateRepositoryProvider)
        .getUpdate(
          workspaceId: workspaceId,
          taskId: taskId,
          updateId: updateId,
        );
    if (submission.isFailed) return Failed(submission.failureOrNull!);
    final reviews = await ref
        .read(taskReviewRepositoryProvider)
        .listReviews(
          workspaceId: workspaceId,
          taskId: taskId,
          updateId: updateId,
        );
    if (reviews.isFailed) return Failed(reviews.failureOrNull!);
    return Success((
      task: task.valueOrNull!,
      submission: submission.valueOrNull!,
      reviews: reviews.valueOrNull!.items.toList(),
    ));
  }

  Future<Result<PlannerTask>> decide({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String updateId,
    required ReviewVerdict verdict,
    required String comment,
    int? progress,
  }) async {
    final actor = ref.read(sessionProvider).session?.id;
    final result = await ref
        .read(taskReviewRepositoryProvider)
        .reviewSubmission(
          workspaceId: workspaceId,
          taskId: taskId,
          expectedVersion: expectedVersion,
          updateId: updateId,
          verdict: verdict,
          comment: comment,
          progress: progress,
        );
    if (ref.mounted &&
        actor == ref.read(sessionProvider).session?.id &&
        result.isSuccess) {
      ref.invalidate(notificationsProvider(workspaceId));
      ref.invalidate(reviewHistoryProvider(workspaceId));
      ref
          .read(taskBoardViewModelProvider(workspaceId).notifier)
          .upsertTaskFromDetail(result.valueOrNull!);
    }
    return result;
  }
}
