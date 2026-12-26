import 'package:planner_frontend/core/l10n/app_strings.dart';

class TaskNotification {
  const TaskNotification({
    required this.id,
    required this.taskId,
    required this.taskKey,
    required this.title,
    required this.actor,
    required this.type,
    required this.summary,
    required this.createdAt,
    required this.read,
  });
  final String id, taskId, taskKey, title, actor, type, summary;
  final DateTime createdAt;
  final bool read;
  String get label => switch (type) {
    'overdue' => AppStrings.tasksDaQuaDeadline,
    'member_joined' => AppStrings.tasksThanhVienMoiThamGia,
    'assigned' => AppStrings.tasksDuocGiaoCongViec,
    'submission' => AppStrings.tasksBanNopChoDuyet,
    'approved' => AppStrings.tasksDaDuyetHoanThanh,
    'changes_requested' => AppStrings.tasksCanChinhSua,
    'reopen_requested' => AppStrings.taskUpdatesYeuCauMoLai,
    'reopen_rejected' => AppStrings.taskUpdatesTuChoiMoLai,
    'reopened' => AppStrings.tasksDaMoLai,
    'withdrawn' => AppStrings.tasksDaRutReview,
    'reopen_cancelled' => AppStrings.taskUpdatesDaHuyYeuCau,
    'review_commented' => AppStrings.tasksNhanXetMoi,
    'progress' => AppStrings.taskUpdatesCapNhatTienDo,
    _ => AppStrings.tasksCapNhatCongViec,
  };
}
