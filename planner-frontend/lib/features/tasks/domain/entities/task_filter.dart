import 'task_status.dart';

final class TaskFilter {
  const TaskFilter({
    this.query = '',
    this.statuses = const [],
    this.topicId,
    this.standalone,
    this.assigneeId,
    this.creatorId,
    this.overdueOnly = false,
    this.cursor,
    this.limit = 100,
  });

  final String query;
  final List<TaskStatus> statuses;
  final String? topicId;
  final bool? standalone;
  final String? assigneeId;
  final String? creatorId;
  final bool overdueOnly;
  final String? cursor;
  final int limit;

  TaskFilter copyWith({
    String? query,
    List<TaskStatus>? statuses,
    String? topicId,
    bool clearTopicId = false,
    bool? standalone,
    bool clearStandalone = false,
    String? assigneeId,
    bool clearAssignee = false,
    bool? overdueOnly,
    String? cursor,
    bool clearCursor = true,
  }) => TaskFilter(
    query: query ?? this.query,
    statuses: statuses ?? this.statuses,
    topicId: clearTopicId ? null : (topicId ?? this.topicId),
    standalone: clearStandalone ? null : (standalone ?? this.standalone),
    assigneeId: clearAssignee ? null : (assigneeId ?? this.assigneeId),
    creatorId: creatorId,
    overdueOnly: overdueOnly ?? this.overdueOnly,
    cursor: clearCursor ? null : (cursor ?? this.cursor),
    limit: limit,
  );
}
