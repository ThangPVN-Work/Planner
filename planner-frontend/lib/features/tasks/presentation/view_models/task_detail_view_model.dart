import 'task_tools_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../core/error/result.dart';
import '../../../../features/task_reviews/domain/entities/evidence.dart';
import '../../../../shared/domain/models/disnote_document.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_status.dart';
import '../../domain/repositories/task_repository.dart';
import '../states/task_detail_state.dart';
import 'task_board_view_model.dart';

typedef TaskDetailScope = ({String workspaceId, String taskId});

final class TaskDetailViewModel extends Notifier<TaskDetailState> {
  TaskDetailViewModel(this.scope);
  final TaskDetailScope scope;

  @override
  TaskDetailState build() {
    ref.watch(sessionProvider);
    Future.microtask(load);
    return TaskDetailState.loading();
  }

  Future<void> load() async {
    state = state.copyWith(
      isLoading: state.task == null,
      clearLoadFailure: true,
    );

    final taskResult = await ref
        .read(taskRepositoryProvider)
        .getTask(workspaceId: scope.workspaceId, taskId: scope.taskId);
    switch (taskResult) {
      case Failed(:final failure):
        state = state.copyWith(isLoading: false, loadFailure: failure);
        return;
      case Success(:final value):
        final updatesResult = await ref
            .read(taskUpdateRepositoryProvider)
            .listUpdates(workspaceId: scope.workspaceId, taskId: scope.taskId);
        state = TaskDetailState(
          isLoading: false,
          task: value,
          updates: updatesResult.valueOrNull?.items ?? const [],
          updatesNextCursor: updatesResult.valueOrNull?.nextCursor,
        );
    }
  }

  Future<void> _syncCommittedTask(PlannerTask committed) async {
    ref.invalidate(notificationsProvider(scope.workspaceId));
    ref.invalidate(reviewHistoryProvider(scope.workspaceId));
    ref
        .read(taskBoardViewModelProvider(scope.workspaceId).notifier)
        .upsertTaskFromDetail(committed);
    final updatesResult = await ref
        .read(taskUpdateRepositoryProvider)
        .listUpdates(workspaceId: scope.workspaceId, taskId: scope.taskId);
    state = state.copyWith(
      task: committed,
      updates: updatesResult.valueOrNull?.items ?? state.updates,
      updatesNextCursor: updatesResult.valueOrNull?.nextCursor,
      isSubmittingAction: false,
      clearActionFailure: true,
      hasConflictPreserveDraft: false,
    );
  }

  Future<bool> saveTaskContent({
    String? title,
    DisNoteDocumentValue? description,
    DateTime? dueAt,
    DateTime? startAt,
    String? priority,
    List<String>? labels,
  }) async {
    final current = state.task;
    if (current == null || state.isSubmittingAction) return false;
    state = state.copyWith(isSubmittingAction: true, clearActionFailure: true);

    final result = await ref
        .read(taskRepositoryProvider)
        .editTask(
          EditTaskCommand(
            workspaceId: scope.workspaceId,
            taskId: current.id,
            expectedVersion: current.version,
            title: title,
            description: description,
            dueAt: dueAt,
            startAt: startAt,
            priority: priority,
            labels: labels,
          ),
        );

    switch (result) {
      case Success(:final value):
        await _syncCommittedTask(value);
        return true;
      case Failed(:final failure):
        if (failure.isConflict) {
          // Refetch server task while preserving UI draft in view!
          final latest = await ref
              .read(taskRepositoryProvider)
              .getTask(workspaceId: scope.workspaceId, taskId: current.id);
          state = state.copyWith(
            task: latest.valueOrNull ?? current,
            isSubmittingAction: false,
            actionFailure: failure,
            hasConflictPreserveDraft: true,
          );
        } else {
          state = state.copyWith(
            isSubmittingAction: false,
            actionFailure: failure,
          );
        }
        return false;
    }
  }

  Future<bool> updateAssignees(List<String> assigneeIds) async {
    final current = state.task;
    if (current == null || state.isSubmittingAction) return false;
    state = state.copyWith(isSubmittingAction: true, clearActionFailure: true);

    final result = await ref
        .read(taskRepositoryProvider)
        .assignTask(
          AssignTaskCommand(
            workspaceId: scope.workspaceId,
            taskId: current.id,
            assigneeIds: assigneeIds,
            expectedVersion: current.version,
          ),
        );
    switch (result) {
      case Success(:final value):
        await _syncCommittedTask(value);
        return true;
      case Failed(:final failure):
        state = state.copyWith(
          isSubmittingAction: false,
          actionFailure: failure,
        );
        return false;
    }
  }

  Future<bool> recordProgress({
    required int progress,
    required String summary,
  }) async {
    final current = state.task;
    if (current == null || state.isSubmittingAction) return false;
    state = state.copyWith(isSubmittingAction: true, clearActionFailure: true);

    final repo = ref.read(taskUpdateRepositoryProvider);
    final result = current.status == TaskStatus.todo && progress == 0
        ? await repo.startTask(
            workspaceId: scope.workspaceId,
            taskId: current.id,
            expectedVersion: current.version,
            summary: summary,
          )
        : await repo.recordProgress(
            workspaceId: scope.workspaceId,
            taskId: current.id,
            expectedVersion: current.version,
            progress: progress,
            summary: summary,
          );

    switch (result) {
      case Success(:final value):
        await _syncCommittedTask(value);
        return true;
      case Failed(:final failure):
        state = state.copyWith(
          isSubmittingAction: false,
          actionFailure: failure,
        );
        if (failure.isConflict) await load();
        return false;
    }
  }

  Future<bool> submitForReview({
    required String summary,
    required List<Evidence> evidence,
  }) async {
    final current = state.task;
    if (current == null || state.isSubmittingAction) return false;
    state = state.copyWith(isSubmittingAction: true, clearActionFailure: true);

    final result = await ref
        .read(submitTaskUseCaseProvider)
        .execute(
          workspaceId: scope.workspaceId,
          taskId: current.id,
          expectedVersion: current.version,
          summary: summary,
          evidence: evidence,
        );

    switch (result) {
      case Success(:final value):
        await _syncCommittedTask(value);
        return true;
      case Failed(:final failure):
        state = state.copyWith(
          isSubmittingAction: false,
          actionFailure: failure,
        );
        if (failure.isConflict) await load();
        return false;
    }
  }

  Future<bool> workflow(
    String action,
    String reason, {
    String? target,
    int? progress,
  }) async {
    final task = state.task;
    if (task == null || state.isSubmittingAction) return false;
    state = state.copyWith(isSubmittingAction: true, clearActionFailure: true);
    final result = await ref
        .read(taskUpdateRepositoryProvider)
        .workflow(task, action, reason, target: target, progress: progress);
    if (!ref.mounted) return false;
    switch (result) {
      case Success(:final value):
        await _syncCommittedTask(value);
        return true;
      case Failed(:final failure):
        state = state.copyWith(
          isSubmittingAction: false,
          actionFailure: failure,
        );
        if (failure.isConflict) await load();
        return false;
    }
  }

  Future<bool> reopenTask({
    required int progress,
    required String summary,
  }) async {
    final current = state.task;
    if (current == null || state.isSubmittingAction) return false;
    state = state.copyWith(isSubmittingAction: true, clearActionFailure: true);

    final result = await ref
        .read(taskUpdateRepositoryProvider)
        .reopenTask(
          workspaceId: scope.workspaceId,
          taskId: current.id,
          expectedVersion: current.version,
          progress: progress,
          summary: summary,
        );
    switch (result) {
      case Success(:final value):
        await _syncCommittedTask(value);
        return true;
      case Failed(:final failure):
        state = state.copyWith(
          isSubmittingAction: false,
          actionFailure: failure,
        );
        return false;
    }
  }
}

final taskDetailViewModelProvider = NotifierProvider.autoDispose
    .family<TaskDetailViewModel, TaskDetailState, TaskDetailScope>(
      TaskDetailViewModel.new,
    );
