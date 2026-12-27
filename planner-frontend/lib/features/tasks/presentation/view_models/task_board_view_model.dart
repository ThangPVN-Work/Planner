import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_filter.dart';
import '../../domain/entities/task_status.dart';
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

  Future<Result<PlannerTask>> editTask(EditTaskCommand command) async {
    final actor = ref.read(sessionProvider).session?.id;
    final result = await ref.read(taskRepositoryProvider).editTask(command);
    if (ref.mounted &&
        actor == ref.read(sessionProvider).session?.id &&
        result.isSuccess) {
      upsertTaskFromDetail(result.valueOrNull!);
    }
    return result;
  }

  Future<Result<String>> uploadTaskAsset({
    required String taskId,
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    final result = await ref
        .read(uploadTaskAssetUseCaseProvider)
        .execute(
          workspaceId: workspaceId,
          taskId: taskId,
          fileName: fileName,
          mimeType: mimeType,
          bytes: bytes,
        );
    return switch (result) {
      Success(:final value) => Success(value.id),
      Failed(:final failure) => Failed(failure),
    };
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

  static int _compareByPosition(PlannerTask a, PlannerTask b) {
    final pa = double.tryParse(a.position);
    final pb = double.tryParse(b.position);
    if (pa != null && pb != null) {
      final cmp = pa.compareTo(pb);
      if (cmp != 0) return cmp;
    } else {
      final cmp = a.position.compareTo(b.position);
      if (cmp != 0) return cmp;
    }
    return a.id.compareTo(b.id);
  }

  List<PlannerTask> _optimisticallyReorder({
    required List<PlannerTask> current,
    required PlannerTask task,
    String? topicId,
    bool standalone = false,
    String? beforeId,
    String? afterId,
  }) {
    final others = current.where((t) => t.id != task.id).toList()
      ..sort(_compareByPosition);
    int target = others.length;
    if (beforeId != null) {
      final idx = others.indexWhere((t) => t.id == beforeId);
      if (idx >= 0) target = idx;
    } else if (afterId != null) {
      final idx = others.indexWhere((t) => t.id == afterId);
      if (idx >= 0) target = idx + 1;
    }
    final lo = target > 0
        ? (double.tryParse(others[target - 1].position) ?? 0.0)
        : 0.0;
    final hi = target < others.length
        ? (double.tryParse(others[target].position) ?? (lo + 2048.0))
        : lo + 2048.0;
    final nextPos = ((lo + hi) / 2).toString();
    final optimisticTask = PlannerTask(
      id: task.id,
      workspaceId: task.workspaceId,
      topicId: standalone ? null : (topicId ?? task.topicId),
      key: task.key,
      title: task.title,
      description: task.description,
      priority: task.priority,
      labels: task.labels,
      startAt: task.startAt,
      importBatch: task.importBatch,
      externalId: task.externalId,
      reopenRequest: task.reopenRequest,
      status: task.status,
      progress: task.progress,
      creatorId: task.creatorId,
      assigneeIds: task.assigneeIds,
      mentionIds: task.mentionIds,
      dueAt: task.dueAt,
      position: nextPos,
      version: task.version,
      currentUpdateId: task.currentUpdateId,
      createdAt: task.createdAt,
      updatedAt: task.updatedAt,
      capabilities: task.capabilities,
    );
    final next = [...others, optimisticTask]..sort(_compareByPosition);
    return List<PlannerTask>.unmodifiable(next);
  }

  Future<bool> moveTask({
    required PlannerTask task,
    String? topicId,
    bool standalone = false,
    String? beforeId,
    String? afterId,
  }) async {
    if (state.busyTaskIds.contains(task.id)) return false;
    final previousTasks = state.tasks;
    final optimisticTasks = _optimisticallyReorder(
      current: previousTasks,
      task: task,
      topicId: topicId,
      standalone: standalone,
      beforeId: beforeId,
      afterId: afterId,
    );
    state = state.copyWith(
      busyTaskIds: {...state.busyTaskIds, task.id},
      tasks: optimisticTasks,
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
        final updatedList =
            state.tasks
                .map((item) => item.id == value.id ? value : item)
                .toList()
              ..sort(_compareByPosition);
        state = state.copyWith(
          busyTaskIds: nextBusy,
          tasks: List<PlannerTask>.unmodifiable(updatedList),
        );
        return true;
      case Failed(:final failure):
        state = state.copyWith(
          busyTaskIds: nextBusy,
          tasks: previousTasks,
          actionFailure: failure,
        );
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
    final previousTasks = state.tasks;
    final optimisticTask = PlannerTask(
      id: task.id,
      workspaceId: task.workspaceId,
      topicId: task.topicId,
      key: task.key,
      title: task.title,
      description: task.description,
      priority: task.priority,
      labels: task.labels,
      startAt: task.startAt,
      importBatch: task.importBatch,
      externalId: task.externalId,
      reopenRequest: task.reopenRequest,
      status: TaskStatus.inProgress,
      progress: task.progress,
      creatorId: task.creatorId,
      assigneeIds: task.assigneeIds,
      mentionIds: task.mentionIds,
      dueAt: task.dueAt,
      position: task.position,
      version: task.version,
      currentUpdateId: task.currentUpdateId,
      createdAt: task.createdAt,
      updatedAt: task.updatedAt,
      capabilities: task.capabilities,
    );
    state = state.copyWith(
      busyTaskIds: {...state.busyTaskIds, task.id},
      tasks: previousTasks.map((t) => t.id == task.id ? optimisticTask : t),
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
        state = state.copyWith(
          busyTaskIds: nextBusy,
          tasks: previousTasks,
          actionFailure: failure,
        );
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
