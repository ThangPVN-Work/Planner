import '../../../../core/error/failure.dart';
import '../../../../features/task_updates/domain/entities/task_update.dart';
import '../../domain/entities/planner_task.dart';

final class TaskDetailState {
  TaskDetailState({
    required this.isLoading,
    this.task,
    Iterable<TaskUpdate> updates = const [],
    this.updatesNextCursor,
    this.isSubmittingAction = false,
    this.loadFailure,
    this.actionFailure,
    this.hasConflictPreserveDraft = false,
  }) : updates = List<TaskUpdate>.unmodifiable(updates);

  factory TaskDetailState.loading() => TaskDetailState(isLoading: true);

  final bool isLoading;
  final PlannerTask? task;
  final List<TaskUpdate> updates;
  final String? updatesNextCursor;
  final bool isSubmittingAction;
  final Failure? loadFailure;
  final Failure? actionFailure;
  final bool hasConflictPreserveDraft;

  TaskDetailState copyWith({
    bool? isLoading,
    PlannerTask? task,
    Iterable<TaskUpdate>? updates,
    String? updatesNextCursor,
    bool? isSubmittingAction,
    Failure? loadFailure,
    bool clearLoadFailure = false,
    Failure? actionFailure,
    bool clearActionFailure = false,
    bool? hasConflictPreserveDraft,
  }) => TaskDetailState(
    isLoading: isLoading ?? this.isLoading,
    task: task ?? this.task,
    updates: updates ?? this.updates,
    updatesNextCursor: updatesNextCursor ?? this.updatesNextCursor,
    isSubmittingAction: isSubmittingAction ?? this.isSubmittingAction,
    loadFailure: clearLoadFailure ? null : (loadFailure ?? this.loadFailure),
    actionFailure: clearActionFailure
        ? null
        : (actionFailure ?? this.actionFailure),
    hasConflictPreserveDraft:
        hasConflictPreserveDraft ?? this.hasConflictPreserveDraft,
  );
}
