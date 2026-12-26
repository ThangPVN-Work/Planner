import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/disnote_document.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../entities/planner_task.dart';
import '../entities/task_filter.dart';

final class CreateTaskCommand {
  const CreateTaskCommand({
    required this.workspaceId,
    required this.title,
    required this.description,
    required this.dueAt,
    required this.assigneeIds,
    this.topicId,
    this.clientRequestId,
    this.priority = 'low',
    this.labels = const [],
    this.startAt,
    this.importBatch,
    this.externalId,
    this.initialProgress,
  });

  final String workspaceId;
  final String title;
  final DisNoteDocumentValue description;
  final DateTime dueAt;
  final List<String> assigneeIds;
  final String? topicId;
  final String? clientRequestId, importBatch, externalId;
  final String priority;
  final int? initialProgress;
  final List<String> labels;
  final DateTime? startAt;
}

final class EditTaskCommand {
  const EditTaskCommand({
    required this.workspaceId,
    required this.taskId,
    required this.expectedVersion,
    this.title,
    this.description,
    this.dueAt,
    this.priority,
    this.labels,
    this.startAt,
  });

  final String workspaceId;
  final String taskId;
  final int expectedVersion;
  final String? title;
  final DisNoteDocumentValue? description;
  final DateTime? dueAt, startAt;
  final String? priority;
  final List<String>? labels;
}

final class AssignTaskCommand {
  const AssignTaskCommand({
    required this.workspaceId,
    required this.taskId,
    required this.assigneeIds,
    required this.expectedVersion,
  });

  final String workspaceId;
  final String taskId;
  final List<String> assigneeIds;
  final int expectedVersion;
}

final class MoveTaskCommand {
  const MoveTaskCommand({
    required this.workspaceId,
    required this.taskId,
    required this.expectedVersion,
    this.topicId,
    this.beforeId,
    this.afterId,
    this.standalone = false,
  });

  final String workspaceId;
  final String taskId;
  final int expectedVersion;
  final String? topicId;
  final String? beforeId;
  final String? afterId;
  final bool standalone;
}

abstract interface class TaskRepository {
  Future<Result<PageResult<PlannerTask>>> listTasks({
    required String workspaceId,
    required TaskFilter filter,
  });

  Future<Result<PlannerTask>> getTask({
    required String workspaceId,
    required String taskId,
  });

  Future<Result<PlannerTask>> getTaskByKey({
    required String workspaceId,
    required String key,
  });

  Future<Result<PlannerTask>> createTask(CreateTaskCommand command);

  Future<Result<PlannerTask>> editTask(EditTaskCommand command);

  Future<Result<PlannerTask>> assignTask(AssignTaskCommand command);

  Future<Result<PlannerTask>> moveTask(MoveTaskCommand command);
}
