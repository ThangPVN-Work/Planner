import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../topics/presentation/views/topic_settings_view.dart';
import 'task_notifications_view.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_status.dart';
import '../view_models/task_board_view_model.dart';
import 'workspace_board.dart';

class TaskBoardView extends ConsumerStatefulWidget {
  const TaskBoardView({
    super.key,
    required this.workspaceId,
    this.urlViewMode,
    this.urlTopicId,
    this.urlQuery,
    this.urlOverdueOnly = false,
  });
  final String workspaceId;
  final String? urlViewMode, urlTopicId, urlQuery;
  final bool urlOverdueOnly;
  @override
  ConsumerState<TaskBoardView> createState() => _TaskBoardViewState();
}

class _TaskBoardViewState extends ConsumerState<TaskBoardView> {
  Future<void> _handleCrossColumnTransition(
    PlannerTask task,
    TaskStatus targetStatus,
  ) async {
    if (task.status == targetStatus) return;
    final vm = ref.read(
      taskBoardViewModelProvider(widget.workspaceId).notifier,
    );

    if (task.status == TaskStatus.todo &&
        targetStatus == TaskStatus.inProgress) {
      final summary = await _promptSummaryDialog(
        title: AppStrings.tasksBatDauThucHien(task.displayKey),
        hint: AppStrings.tasksGhiChuBatDauCongViecVi,
        confirmLabel: AppStrings.tasksBatDauStart,
      );
      if (summary != null && summary.isNotEmpty) {
        await vm.quickStartTask(task: task, summary: summary);
      }
      return;
    }

    if ((task.status == TaskStatus.todo ||
            task.status == TaskStatus.inProgress) &&
        targetStatus == TaskStatus.inReview) {
      // Submission requires evidence -> open Task Detail directly!
      context.go(AppRoutes.taskDetail(widget.workspaceId, task.id));
      return;
    }

    if (task.status == TaskStatus.inReview && targetStatus == TaskStatus.done) {
      if (task.currentUpdateId != null) {
        context.go(
          AppRoutes.submissionReview(
            widget.workspaceId,
            task.id,
            task.currentUpdateId!,
          ),
        );
      } else {
        context.go(AppRoutes.taskDetail(widget.workspaceId, task.id));
      }
      return;
    }

    if ((task.status == TaskStatus.inReview ||
            task.status == TaskStatus.done) &&
        targetStatus == TaskStatus.inProgress) {
      context.go(AppRoutes.taskDetail(widget.workspaceId, task.id));
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.tasksChuyenDoiTrangThaiNayCanThuc),
        ),
      );
    }
  }

  Future<String?> _promptSummaryDialog({
    required String title,
    required String hint,
    required String confirmLabel,
  }) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: AppTypography.h3),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: TextField(
            controller: ctrl,
            maxLines: 3,
            autofocus: true,
            decoration: InputDecoration(hintText: hint),
          ),
        ),
        actions: [
          AppButton(
            label: AppStrings.commonCancel,
            variant: AppButtonVariant.outline,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            label: confirmLabel,
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      widget.urlViewMode == TaskViewModes.topics
      ? TopicSettingsView(workspaceId: widget.workspaceId)
      : widget.urlViewMode == TaskViewModes.notifications
      ? TaskNotificationsView(workspaceId: widget.workspaceId)
      : WorkspaceBoard(
          key: ValueKey(GoRouterState.of(context).uri.toString()),
          workspaceId: widget.workspaceId,
          mode: widget.urlViewMode ?? TaskViewModes.kanban,
          topicId: widget.urlTopicId,
          query: widget.urlQuery,
          overdue: widget.urlOverdueOnly,
          batchId: GoRouterState.of(context).uri.queryParameters["batch"],
          onTransition: _handleCrossColumnTransition,
        );
}
