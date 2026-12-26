import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_filter.dart';
import '../../domain/repositories/task_repository.dart';
import '../states/task_board_state.dart';

final class TaskBoardViewModel extends Notifier<TaskBoardState> {
  TaskBoardViewModel(this.workspaceId);

  final String workspaceId;
  int _queryGeneration = 0;
  bool loadEntireWorkspace = false;

  @override
  TaskBoardState build() {
    ref.watch(sessionProvider);
    Future.microtask(() => loadInitial());
    return TaskBoardState.initial(workspaceId);
  }

  Future<Result<PlannerTask>> createTask(CreateTaskCommand command) async {
    final actor = ref.read(sessionProvider).session?.id;
    final result = await ref.read(taskRepositoryProvider).createTask(command);
    if (ref.mounted &&
        actor == ref.read(sessionProvider).session?.id &&
        result.isSuccess) {
      upsertTaskFromDetail(result.valueOrNull!);
    }
    return result;
  }

  Future<void> loadInitial({TaskFilter? overrideFilter}) async {
    final activeFilter = overrideFilter ?? state.filter;
    final gen = ++_queryGeneration;

    state = state.copyWith(
      filter: activeFilter,
      loadStatus: state.tasks.isEmpty
          ? BoardLoadStatus.initialLoading
          : BoardLoadStatus.refreshing,
      clearFailure: true,
      clearActionFailure: true,
      isLoadingMore: false,
    );

    final repo = ref.read(taskRepositoryProvider);
    final result = await collectPages<PlannerTask>(
      (cursor) => repo.listTasks(
        workspaceId: workspaceId,
        filter: activeFilter.copyWith(
          cursor: cursor,
          clearCursor: cursor == null,
        ),
      ),
      active: () =>
          ref.mounted && gen == _queryGeneration && loadEntireWorkspace,
    );
    if (!ref.mounted || gen != _queryGeneration) return;

    switch (result) {
      case Success(:final value):
        state = state.copyWith(
          loadStatus: BoardLoadStatus.loaded,
          tasks: value.items,
          nextCursor: value.nextCursor,
          clearNextCursor: value.nextCursor == null,
          clearFailure: true,
        );
      case Failed(:final failure):
        state = state.copyWith(
          loadStatus: BoardLoadStatus.error,
          failure: failure,
        );
    }
  }

  Future<void> applyFilter(TaskFilter nextFilter) =>
      loadInitial(overrideFilter: nextFilter);

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore) return;
    final gen = _queryGeneration;
    state = state.copyWith(isLoadingMore: true);

    final result = await ref
        .read(taskRepositoryProvider)
        .listTasks(
          workspaceId: workspaceId,
          filter: state.filter.copyWith(
            cursor: state.nextCursor,
            clearCursor: false,
          ),
        );
    if (!ref.mounted || gen != _queryGeneration) return;

    switch (result) {
      case Success(:final value):
        final merged = <String, PlannerTask>{
          for (final item in state.tasks) item.id: item,
          for (final item in value.items) item.id: item,
        };
        state = state.copyWith(
          isLoadingMore: false,
          tasks: merged.values,
          nextCursor: value.nextCursor,
          clearNextCursor: value.nextCursor == null,
        );
      case Failed(:final failure):
        state = state.copyWith(isLoadingMore: false, actionFailure: failure);
    }
  }

  Future<bool> moveTask({
    required PlannerTask task,
    String? topicId,
    bool standalone = false,
    String? beforeId,
    String? afterId,
  }) async {
    if (state.busyTaskIds.contains(task.id)) return false;
    state = state.copyWith(
      busyTaskIds: {...state.busyTaskIds, task.id},
      clearActionFailure: true,
    );

    final result = await ref
        .read(moveTaskUseCaseProvider)
        .execute(
          MoveTaskCommand(
            workspaceId: workspaceId,
            taskId: task.id,
            expectedVersion: task.version,
            topicId: topicId,
            standalone: standalone,
            beforeId: beforeId,
            afterId: afterId,
          ),
        );

    final nextBusy = {...state.busyTaskIds}..remove(task.id);
    switch (result) {
      case Success(:final value):
        final updatedList = state.tasks
            .map((item) => item.id == value.id ? value : item)
            .toList(growable: false);
        state = state.copyWith(busyTaskIds: nextBusy, tasks: updatedList);
        return true;
      case Failed(:final failure):
        state = state.copyWith(busyTaskIds: nextBusy, actionFailure: failure);
        if (failure.isConflict) {
          await loadInitial();
        }
        return false;
    }
  }

  Future<bool> quickStartTask({
    required PlannerTask task,
    required String summary,
  }) async {
    if (state.busyTaskIds.contains(task.id)) return false;
    state = state.copyWith(
      busyTaskIds: {...state.busyTaskIds, task.id},
      clearActionFailure: true,
    );
    final result = await ref
        .read(taskUpdateRepositoryProvider)
        .startTask(
          workspaceId: workspaceId,
          taskId: task.id,
          expectedVersion: task.version,
          summary: summary,
        );
    final nextBusy = {...state.busyTaskIds}..remove(task.id);
    switch (result) {
      case Success(:final value):
        state = state.copyWith(
          busyTaskIds: nextBusy,
          tasks: state.tasks.map((t) => t.id == value.id ? value : t),
        );
        return true;
      case Failed(:final failure):
        state = state.copyWith(busyTaskIds: nextBusy, actionFailure: failure);
        if (failure.isConflict) await loadInitial();
        return false;
    }
  }

  Future<bool> quickReopenTask({
    required PlannerTask task,
    required int progress,
    required String summary,
  }) async {
    if (state.busyTaskIds.contains(task.id)) return false;
    state = state.copyWith(
      busyTaskIds: {...state.busyTaskIds, task.id},
      clearActionFailure: true,
    );
    final result = await ref
        .read(taskUpdateRepositoryProvider)
        .reopenTask(
          workspaceId: workspaceId,
          taskId: task.id,
          expectedVersion: task.version,
          progress: progress,
          summary: summary,
        );
    final nextBusy = {...state.busyTaskIds}..remove(task.id);
    switch (result) {
      case Success(:final value):
        state = state.copyWith(
          busyTaskIds: nextBusy,
          tasks: state.tasks.map((t) => t.id == value.id ? value : t),
        );
        return true;
      case Failed(:final failure):
        state = state.copyWith(busyTaskIds: nextBusy, actionFailure: failure);
        if (failure.isConflict) await loadInitial();
        return false;
    }
  }

  void upsertTaskFromDetail(PlannerTask committed) {
    final exists = state.tasks.any((t) => t.id == committed.id);
    final nextList = exists
        ? state.tasks.map((t) => t.id == committed.id ? committed : t).toList()
        : [committed, ...state.tasks];
    state = state.copyWith(tasks: nextList);
  }
}

final taskBoardViewModelProvider = NotifierProvider.autoDispose
    .family<TaskBoardViewModel, TaskBoardState, String>(TaskBoardViewModel.new);
