import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../task_reviews/domain/entities/evidence.dart';
import '../../../task_reviews/domain/entities/submission_snapshot.dart';
import '../../../tasks/domain/entities/task_status.dart';

enum UpdateType {
  created('created', AppStrings.taskUpdatesKhoiTaoTask),
  started('started', AppStrings.taskUpdatesBatDauThucHien),
  progress('progress', AppStrings.taskUpdatesCapNhatTienDo),
  submission('submission', AppStrings.taskUpdatesNopBaiChoReview),
  commented('review_commented', AppStrings.taskUpdatesNhanXetReview),
  approved('approved', AppStrings.taskUpdatesDaPheDuyetHoanThanh),
  changesRequested(
    'changes_requested',
    AppStrings.taskUpdatesYeuCauChinhSuaLai,
  ),
  edited('edited', AppStrings.taskUpdatesChinhSuaNoiDung),
  moved('moved', AppStrings.taskUpdatesDiChuyenViTriTopic),
  assigned('assigned', AppStrings.taskUpdatesCapNhatNguoiThucHien),
  withdrawn('withdrawn', AppStrings.taskUpdatesRutReview),
  requested('reopen_requested', AppStrings.taskUpdatesYeuCauMoLai),
  cancelled('reopen_cancelled', AppStrings.taskUpdatesDaHuyYeuCau),
  rejected('reopen_rejected', AppStrings.taskUpdatesTuChoiMoLai),
  reopened('reopened', AppStrings.taskUpdatesMoLaiCongViec);

  const UpdateType(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static UpdateType parse(String raw) => values.firstWhere(
    (item) => item.apiValue == raw,
    orElse: () =>
        throw FormatException(AppStrings.taskUpdatesUnknownUpdateType(raw)),
  );
}

final class TaskUpdate {
  TaskUpdate({
    required this.id,
    required this.taskId,
    required this.updaterId,
    required this.type,
    required this.status,
    required this.progress,
    required this.summary,
    required this.taskVersion,
    required this.createdAt,
    Iterable<String> mentionIds = const [],
    Iterable<Evidence> evidence = const [],
    this.snapshot,
  }) : mentionIds = List<String>.unmodifiable(mentionIds),
       evidence = List<Evidence>.unmodifiable(evidence);

  final String id;
  final String taskId;
  final String updaterId;
  final UpdateType type;
  final TaskStatus status;
  final int progress;
  final String summary;
  final int taskVersion;
  final DateTime createdAt;
  final List<String> mentionIds;
  final List<Evidence> evidence;
  final SubmissionSnapshot? snapshot;

  PullRequestEvidence? get firstPullRequest {
    for (final item in evidence) {
      if (item is PullRequestEvidence) return item;
    }
    return null;
  }
}
