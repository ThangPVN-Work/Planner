import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../task_reviews/data/dtos/evidence_dto.dart';
import '../../../task_reviews/domain/entities/evidence.dart';
import '../../../tasks/domain/entities/task_status.dart';
import '../../domain/entities/task_update.dart';

abstract final class TaskUpdateDto {
  static TaskUpdate fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final taskId = json['taskId'];
    final updater = json['task_updater'] ?? json['creator'] ?? '';
    final typeRaw = json['update_type'];
    final statusRaw = json['status'];
    final progressRaw = json['progress'];
    final summaryRaw = json['summary'];
    final taskVersionRaw = json['taskVersion'];
    final createdAtRaw = json['createdAt'];

    if (id is! String ||
        taskId is! String ||
        typeRaw is! String ||
        statusRaw is! String ||
        progressRaw is! num ||
        summaryRaw is! String ||
        taskVersionRaw is! num ||
        createdAtRaw is! String) {
      throw const FormatException(
        AppStrings.taskUpdatesInvalidTaskupdatePayload,
      );
    }

    final rawEvidence = json['evidence'];
    final evidenceList = rawEvidence is List
        ? rawEvidence
              .whereType<Map>()
              .map(
                (item) => EvidenceDto.fromJson(Map<String, Object?>.from(item)),
              )
              .toList(growable: false)
        : const <Evidence>[];

    final rawSnapshot = json['snapshot'];
    final snapshot = rawSnapshot is Map
        ? EvidenceDto.parseSnapshot(Map<String, Object?>.from(rawSnapshot))
        : null;

    final rawMentions = json['mentions'];
    final mentions = rawMentions is List
        ? rawMentions.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    return TaskUpdate(
      id: id,
      taskId: taskId,
      updaterId: updater.toString(),
      type: UpdateType.parse(typeRaw),
      status: TaskStatus.parse(statusRaw),
      progress: progressRaw.toInt(),
      summary: summaryRaw,
      taskVersion: taskVersionRaw.toInt(),
      createdAt: DateTime.parse(createdAtRaw).toUtc(),
      mentionIds: mentions,
      evidence: evidenceList,
      snapshot: snapshot,
    );
  }
}
