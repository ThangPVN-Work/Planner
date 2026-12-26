import '../../../../core/error/failure.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_filter.dart';

enum BoardLoadStatus { initialLoading, loaded, refreshing, error }

final class TaskBoardState {
  TaskBoardState({
    required this.workspaceId,
    required this.loadStatus,
    required Iterable<PlannerTask> tasks,
    required this.filter,
    this.nextCursor,
    this.isLoadingMore = false,
    this.busyTaskIds = const {},
    this.failure,
    this.actionFailure,
  }) : tasks = List<PlannerTask>.unmodifiable(tasks);

  factory TaskBoardState.initial(String workspaceId) => TaskBoardState(
    workspaceId: workspaceId,
    loadStatus: BoardLoadStatus.initialLoading,
    tasks: const [],
    filter: const TaskFilter(),
  );

  final String workspaceId;
  final BoardLoadStatus loadStatus;
  final List<PlannerTask> tasks;
  final TaskFilter filter;
  final String? nextCursor;
  final bool isLoadingMore;
  final Set<String> busyTaskIds;
  final Failure? failure;
  final Failure? actionFailure;

  bool get hasMore => nextCursor != null && nextCursor!.isNotEmpty;

  TaskBoardState copyWith({
    BoardLoadStatus? loadStatus,
    Iterable<PlannerTask>? tasks,
    TaskFilter? filter,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? isLoadingMore,
    Set<String>? busyTaskIds,
    Failure? failure,
    bool clearFailure = false,
    Failure? actionFailure,
    bool clearActionFailure = false,
  }) => TaskBoardState(
    workspaceId: workspaceId,
    loadStatus: loadStatus ?? this.loadStatus,
    tasks: tasks ?? this.tasks,
    filter: filter ?? this.filter,
    nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    busyTaskIds: busyTaskIds ?? this.busyTaskIds,
    failure: clearFailure ? null : (failure ?? this.failure),
    actionFailure: clearActionFailure
        ? null
        : (actionFailure ?? this.actionFailure),
  );
}
