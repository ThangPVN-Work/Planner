import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../shared/domain/models/disnote_document.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_capabilities.dart';
import '../../domain/entities/task_status.dart';

abstract final class TaskMapper {
  static PlannerTask fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final workspaceId = json['workspaceId'];
    final key = json['key'];
    final title = json['title'];
    final rawDesc = json['description'];
    final creator = json['creator'];
    final statusRaw = json['status'];
    final progressRaw = json['progress'];
    final dueAtRaw = json['dueAt'];
    final positionRaw = json['position'];
    final versionRaw = json['version'];
    final updatedAtRaw = json['updatedAt'];

    if (id is! String ||
        workspaceId is! String ||
        key is! String ||
        title is! String ||
        rawDesc is! Map ||
        creator is! String ||
        statusRaw is! String ||
        progressRaw is! num ||
        dueAtRaw is! String ||
        positionRaw is! String ||
        versionRaw is! num ||
        updatedAtRaw is! String) {
      throw const FormatException(
        AppStrings.tasksInvalidTaskPayloadFromBackend,
      );
    }

    final hasCapabilities =
        json.containsKey('canEdit') ||
        json.containsKey('canSubmit') ||
        json.containsKey('canReview');

    final capabilities = hasCapabilities
        ? TaskCapabilities(
            overdue: json['overdue'] == true,
            canEdit: json['canEdit'] == true,
            canSubmit: json['canSubmit'] == true,
            canReview: json['canReview'] == true,
          )
        : null;

    final createdAtRaw = json['createdAt'];

    final request = json['reopenRequest'];
    return PlannerTask(
      priority: json['priority'] as String? ?? 'low',
      labels: _stringList(json['labels']),
      startAt: DateTime.tryParse(json['startAt']?.toString() ?? ''),
      externalId: json['externalId'] as String?,
      importBatch: json['importBatch'] as String?,
      reopenRequest: request is Map
          ? ReopenRequest(
              request['requester'] as String,
              TaskStatus.parse(request['target'] as String),
              request['progress'] as int,
              request['reason'] as String,
            )
          : null,
      id: id,
      workspaceId: workspaceId,
      topicId: json['topicId'] as String?,
      key: key,
      title: title,
      description: DisNoteDocumentValue.fromJson(
        Map<String, Object?>.from(rawDesc),
      ),
      creatorId: creator,
      assigneeIds: _stringList(json['assignee']),
      mentionIds: _stringList(json['mentions']),
      status: TaskStatus.parse(statusRaw),
      progress: progressRaw.toInt(),
      dueAt: DateTime.parse(dueAtRaw).toUtc(),
      position: positionRaw,
      version: versionRaw.toInt(),
      createdAt: createdAtRaw is String
          ? DateTime.parse(createdAtRaw).toUtc()
          : null,
      updatedAt: DateTime.parse(updatedAtRaw).toUtc(),
      currentUpdateId: json['currentUpdateId'] as String?,
      capabilities: capabilities,
    );
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return raw.map((item) => item.toString()).toList(growable: false);
  }
}
