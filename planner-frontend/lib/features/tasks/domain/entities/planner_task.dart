import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../shared/domain/models/disnote_document.dart';
import 'task_capabilities.dart';
import 'task_status.dart';

const priorities = {
  'low': AppStrings.tasksThap,
  'medium': AppStrings.tasksTrungBinh,
  'high': AppStrings.priorityHigh,
  'urgent': AppStrings.tasksKhan,
};

final class ReopenRequest {
  const ReopenRequest(this.requester, this.target, this.progress, this.reason);
  final String requester, reason;
  final TaskStatus target;
  final int progress;
}

final class PlannerTask {
  PlannerTask({
    required this.id,
    required this.workspaceId,
    required this.key,
    required this.title,
    required this.description,
    required this.creatorId,
    required Iterable<String> assigneeIds,
    required Iterable<String> mentionIds,
    required this.status,
    required this.progress,
    required this.dueAt,
    required this.position,
    required this.version,
    required this.updatedAt,
    this.createdAt,
    this.startAt,
    this.priority = 'low',
    this.labels = const [],
    this.reopenRequest,
    this.importBatch,
    this.externalId,
    this.topicId,
    this.currentUpdateId,
    this.capabilities,
  }) : assigneeIds = List<String>.unmodifiable(assigneeIds),
       mentionIds = List<String>.unmodifiable(mentionIds);

  final DateTime? startAt;
  final String priority;
  final String? importBatch, externalId;
  final List<String> labels;
  final ReopenRequest? reopenRequest;
  final String id;
  final String workspaceId;
  final String? topicId;
  final String key;
  final String title;
  final DisNoteDocumentValue description;
  final String creatorId;
  final List<String> assigneeIds;
  final List<String> mentionIds;
  final TaskStatus status;
  final int progress;
  final DateTime dueAt;
  final String position;
  final int version;
  final DateTime? createdAt;
  final DateTime updatedAt;
  final String? currentUpdateId;
  final TaskCapabilities? capabilities;

  String get displayKey => key.startsWith('#') ? key : '#$key';

  /// Overdue check strictly follows server policy:
  /// Only `todo` or `in_progress` with `dueAt < serverNowUtc` is overdue.
  bool isOverdueAt(DateTime serverNowUtc) {
    if (capabilities != null) return capabilities!.overdue;
    return (status == TaskStatus.todo || status == TaskStatus.inProgress) &&
        dueAt.toUtc().isBefore(serverNowUtc.toUtc());
  }

  String urgencyLabelAt(DateTime serverNowUtc) =>
      priorities[priority] ?? AppStrings.tasksThap;
}
