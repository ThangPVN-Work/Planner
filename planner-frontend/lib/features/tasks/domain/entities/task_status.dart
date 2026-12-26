import 'package:planner_frontend/core/l10n/app_strings.dart';

enum TaskStatus {
  todo('todo', AppStrings.statusTodo, AppStrings.tasksCanLam),
  inProgress(
    'in_progress',
    AppStrings.statusInProgress,
    AppStrings.graphDangLam,
  ),
  inReview('in_review', AppStrings.statusInReview, AppStrings.tasksChoReview),
  done('done', AppStrings.statusCompleted, AppStrings.tasksHoanThanh);

  const TaskStatus(this.apiValue, this.englishLabel, this.vietnameseLabel);
  final String apiValue;
  final String englishLabel;
  final String vietnameseLabel;

  bool get isEditableByPolicy =>
      this == TaskStatus.todo || this == TaskStatus.inProgress;

  static TaskStatus parse(String raw) {
    for (final status in TaskStatus.values) {
      if (status.apiValue == raw) return status;
    }
    throw FormatException(AppStrings.tasksUnsupportedTaskStatus(raw));
  }
}
