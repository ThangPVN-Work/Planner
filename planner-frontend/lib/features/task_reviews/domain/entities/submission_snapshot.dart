import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../shared/domain/models/disnote_document.dart';

final class SubmissionSnapshot {
  SubmissionSnapshot({
    required this.title,
    required this.description,
    required Iterable<String> assigneeIds,
    required Iterable<String> mentionIds,
  }) : assigneeIds = List<String>.unmodifiable(assigneeIds),
       mentionIds = List<String>.unmodifiable(mentionIds);

  final String title;
  final DisNoteDocumentValue description;
  final List<String> assigneeIds;
  final List<String> mentionIds;
}

enum ReviewVerdict {
  comment('comment', AppStrings.taskReviewsNhanXet),
  approved('approved', AppStrings.taskReviewsPheDuyetHoanThanh),
  changesRequested('changes_requested', AppStrings.taskReviewsYeuCauChinhSua);

  const ReviewVerdict(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static ReviewVerdict parse(String raw) => values.firstWhere(
    (item) => item.apiValue == raw,
    orElse: () =>
        throw FormatException(AppStrings.taskReviewsUnknownReviewVerdict(raw)),
  );
}

final class TaskReview {
  const TaskReview({
    required this.id,
    required this.taskId,
    required this.updateId,
    required this.creatorId,
    required this.verdict,
    required this.comment,
    required this.createdAt,
  });

  final String id;
  final String taskId;
  final String updateId;
  final String creatorId;
  final ReviewVerdict verdict;
  final String comment;
  final DateTime createdAt;
}
