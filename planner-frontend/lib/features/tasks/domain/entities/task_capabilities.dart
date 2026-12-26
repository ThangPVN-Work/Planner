final class TaskCapabilities {
  const TaskCapabilities({
    required this.overdue,
    required this.canEdit,
    required this.canSubmit,
    required this.canReview,
  });

  final bool overdue;
  final bool canEdit;
  final bool canSubmit;
  final bool canReview;
}
