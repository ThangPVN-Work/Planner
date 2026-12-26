import '../../domain/entities/task_filter.dart';
import '../../domain/repositories/task_repository.dart';

abstract final class TaskRequestMapper {
  static Map<String, Object?> toQueryMap(TaskFilter filter) =>
      <String, Object?>{
        'limit': filter.limit,
        if (filter.cursor != null && filter.cursor!.isNotEmpty)
          'cursor': filter.cursor,
        if (filter.query.trim().isNotEmpty) 'q': filter.query.trim(),
        if (filter.statuses.isNotEmpty)
          'status': filter.statuses.map((s) => s.apiValue).join(','),
        if (filter.topicId != null && filter.topicId!.isNotEmpty)
          'topicId': filter.topicId,
        if (filter.standalone != null) 'standalone': filter.standalone,
        if (filter.assigneeId != null && filter.assigneeId!.isNotEmpty)
          'assignee': filter.assigneeId,
        if (filter.creatorId != null && filter.creatorId!.isNotEmpty)
          'creator': filter.creatorId,
        if (filter.overdueOnly) 'overdue': true,
      };

  static Map<String, Object?> toCreateJson(
    CreateTaskCommand cmd,
  ) => <String, Object?>{
    'title': cmd.title.trim(),
    'priority': cmd.priority,
    'labels': cmd.labels,
    'startAt': ?cmd.startAt?.toUtc().toIso8601String(),
    'importBatch': ?cmd.importBatch,
    'externalId': ?cmd.externalId,
    'initialProgress': ?cmd.initialProgress,
    'description': cmd.description.toJson(),
    'dueAt': cmd.dueAt.toUtc().toIso8601String(),
    'assignee': cmd.assigneeIds,
    if (cmd.topicId != null && cmd.topicId!.isNotEmpty) 'topicId': cmd.topicId,
    if (cmd.clientRequestId != null && cmd.clientRequestId!.isNotEmpty)
      'clientRequestId': cmd.clientRequestId,
  };

  static Map<String, Object?> toEditJson(EditTaskCommand cmd) =>
      <String, Object?>{
        'priority': ?cmd.priority,
        'labels': ?cmd.labels,
        'startAt': ?cmd.startAt?.toUtc().toIso8601String(),
        if (cmd.title != null) 'title': cmd.title!.trim(),
        if (cmd.description != null) 'description': cmd.description!.toJson(),
        if (cmd.dueAt != null) 'dueAt': cmd.dueAt!.toUtc().toIso8601String(),
        'expectedVersion': cmd.expectedVersion,
      };

  static Map<String, Object?> toAssignJson(AssignTaskCommand cmd) =>
      <String, Object?>{
        'assignee': cmd.assigneeIds,
        'expectedVersion': cmd.expectedVersion,
      };

  static Map<String, Object?> toMoveJson(
    MoveTaskCommand cmd,
  ) => <String, Object?>{
    if (cmd.topicId != null && cmd.topicId!.isNotEmpty) 'topicId': cmd.topicId,
    if (cmd.standalone) 'standalone': true,
    if (cmd.beforeId != null && cmd.beforeId!.isNotEmpty)
      'beforeId': cmd.beforeId,
    if (cmd.afterId != null && cmd.afterId!.isNotEmpty) 'afterId': cmd.afterId,
    'expectedVersion': cmd.expectedVersion,
  };
}
