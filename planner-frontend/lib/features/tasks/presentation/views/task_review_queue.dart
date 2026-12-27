import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../../../shared/presentation/formatters/date_time_formatter.dart';
import '../../../task_reviews/presentation/views/submission_review_view.dart';
import '../../../workspaces/presentation/view_models/workspace_view_model.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_status.dart';
import '../view_models/task_tools_providers.dart';
import '../widgets/assignee_picker.dart';
import 'task_detail_view.dart';

class TaskReviewQueue extends ConsumerStatefulWidget {
  const TaskReviewQueue({
    super.key,
    required this.workspace,
    required this.tasks,
    required this.owner,
    required this.user,
    required this.names,
    required this.tint,
    this.canManageReviewers = false,
  });
  final String workspace, user;
  final List<PlannerTask> tasks;
  final bool owner;
  final bool canManageReviewers;
  final String Function(PlannerTask) names;
  final Color Function(PlannerTask) tint;
  @override
  ConsumerState<TaskReviewQueue> createState() => _QueueState();
}

class _QueueState extends ConsumerState<TaskReviewQueue> {
  int tab = 0;
  String? selected;
  String query = '';

  Future<void> _manageReviewers() async {
    final space = await ref.read(
      activeWorkspaceProvider(widget.workspace).future,
    );
    final members = await ref.read(
      workspaceMembersProvider(widget.workspace).future,
    );
    if (!mounted) return;
    var selectedIds = space.reviewerIds.toSet();
    var saving = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(AppStrings.reviewChonNguoiDuyet, style: AppTypography.h3),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.reviewMoTaChonNguoiDuyet,
                    style: AppTypography.bodyS,
                  ),
                  const SizedBox(height: 14),
                  AssigneePicker(
                    members: members,
                    selectedIds: selectedIds,
                    enabled: !saving,
                    onChanged: (next) => setDialog(() => selectedIds = next),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      error!,
                      style: AppTypography.bodyS.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            AppButton(
              label: AppStrings.commonCancel,
              variant: AppButtonVariant.outline,
              onPressed: saving ? null : () => Navigator.of(ctx).pop(),
            ),
            AppButton(
              label: AppStrings.commonSaveChanges,
              isLoading: saving,
              onPressed: () async {
                setDialog(() {
                  saving = true;
                  error = null;
                });
                final res = await ref
                    .read(workspaceViewModelProvider.notifier)
                    .updateReviewers(
                      workspace: space,
                      reviewerIds: selectedIds.toList(growable: false),
                    );
                if (!ctx.mounted) return;
                switch (res) {
                  case Success():
                    Navigator.of(ctx).pop();
                  case Failed(:final failure):
                    setDialog(() {
                      saving = false;
                      error = failure.message;
                    });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final space = ref.watch(activeWorkspaceProvider(widget.workspace)).value;
    final reviewerCount = space?.reviewerIds.length ?? 0;
    final data = ref.watch(reviewHistoryProvider(widget.workspace));
    final matching = widget.tasks.where(
      (t) =>
          '${t.key} ${t.title} ${widget.names(t)} ${t.reopenRequest?.reason ?? ""}'
              .toLowerCase()
              .contains(query.toLowerCase()),
    );
    final reviews = matching
        .where(
          (t) =>
              t.status == TaskStatus.inReview &&
              (widget.owner || t.assigneeIds.contains(widget.user)),
        )
        .toList();
    final requests = matching
        .where(
          (t) =>
              t.reopenRequest != null &&
              (widget.owner || t.reopenRequest!.requester == widget.user),
        )
        .toList();
    final processed = (data.value ?? [])
        .where(
          (event) => '${event.taskKey} ${event.title} ${event.summary}'
              .toLowerCase()
              .contains(query.toLowerCase()),
        )
        .toList();
    final items = tab == 0 ? reviews : requests,
        task = (tab == 0 ? reviews : requests)
            .where((t) => t.id == selected)
            .firstOrNull;
    final event = processed.where((e) => e.id == selected).firstOrNull;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              widget.owner
                  ? AppStrings.appTrungTamDuyet
                  : AppStrings.appYeuCauCuaToi,
              style: AppTypography.h2,
            ),
            if (widget.canManageReviewers)
              OutlinedButton.icon(
                onPressed: _manageReviewers,
                icon: const PlannerSvgIcon(PlannerAssets.iconUsers, size: 16),
                label: Text(AppStrings.reviewNguoiDuyet(reviewerCount)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          tab == 0
              ? AppStrings.tasksTaskChoReviewXemDuMinhChung(reviews.length)
              : tab == 1
              ? AppStrings.tasksYeuCauMoLaiDangChoXu(requests.length)
              : AppStrings.tasksKetQuaDuyetVaYeuCauDa,
          style: AppTypography.bodyS,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (i, label) in [
              'Review · ${reviews.length}',
              AppStrings.tasksMoLai(requests.length),
              AppStrings.tasksDaXuLy(processed.length),
            ].indexed)
              ChoiceChip(
                label: Text(label),
                selected: tab == i,
                onSelected: (_) => setState(() {
                  tab = i;
                  selected = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 20),
        TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(
            hintText: AppStrings.tasksTimTheoMaTaskNguoiGui,
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: LayoutBuilder(
            builder: (_, box) {
              final narrow = box.maxWidth < 850;
              final list = tab == 2
                  ? data.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => TextButton(
                        onPressed: () => ref.invalidate(
                          reviewHistoryProvider(widget.workspace),
                        ),
                        child: const Text(AppStrings.tasksTaiLaiLichSu),
                      ),
                      data: (_) => ListView(
                        children: [
                          if (processed.isEmpty)
                            const PlannerPanel(
                              child: Text(AppStrings.tasksChuaCoKetQuaXuLy),
                            ),
                          for (final record in processed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: AppColors.canvasWarm,
                                borderRadius: BorderRadius.circular(6),
                                child: ListTile(
                                  title: Text(
                                    AppStrings.formatSeparatedPair(
                                      record.taskKey,
                                      record.label,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${record.summary}\n${DateTimeFormatter.stageLogTimestamp(record.createdAt)}',
                                  ),
                                  onTap: () {
                                    if (narrow) {
                                      context.go(
                                        AppRoutes.taskDetail(
                                          widget.workspace,
                                          record.taskId,
                                        ),
                                      );
                                    } else {
                                      setState(() => selected = record.id);
                                    }
                                  },
                                ),
                              ),
                            ),
                        ],
                      ),
                    )
                  : ListView(
                      children: [
                        if (items.isEmpty)
                          const PlannerPanel(
                            child: Text(
                              AppStrings.tasksKhongCoCongViecTrongMucNay,
                            ),
                          ),
                        for (final item in items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: widget.tint(item),
                              borderRadius: BorderRadius.circular(6),
                              child: ListTile(
                                selected: item.id == selected,
                                title: Text(
                                  AppStrings.formatSeparatedPair(
                                    item.key,
                                    item.title,
                                  ),
                                  style: AppTypography.labelM,
                                ),
                                subtitle: Text(
                                  item.reopenRequest == null
                                      ? AppStrings.tasksFormatted9(
                                          widget.names(item),
                                          item.progress,
                                        )
                                      : AppStrings.tasksFormatted10(
                                          widget.names(item),
                                          item
                                              .reopenRequest!
                                              .target
                                              .englishLabel,
                                          item.reopenRequest!.reason,
                                        ),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  if (narrow) {
                                    context.go(
                                      tab == 0 && item.currentUpdateId != null
                                          ? AppRoutes.submissionReview(
                                              widget.workspace,
                                              item.id,
                                              item.currentUpdateId!,
                                            )
                                          : AppRoutes.taskDetail(
                                              widget.workspace,
                                              item.id,
                                            ),
                                    );
                                  } else {
                                    setState(() => selected = item.id);
                                  }
                                },
                              ),
                            ),
                          ),
                      ],
                    );
              if (narrow) return list;
              final details = tab == 2
                  ? (event == null
                        ? null
                        : Align(
                            alignment: Alignment.topCenter,
                            child: PlannerPanel(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppStrings.formatSeparatedPair(
                                      event.taskKey,
                                      event.label,
                                    ),
                                    style: AppTypography.h3,
                                  ),
                                  const SizedBox(height: 20),
                                  Text(event.title),
                                  const SizedBox(height: 16),
                                  Text(event.summary),
                                  const SizedBox(height: 16),
                                  Text(
                                    DateTimeFormatter.stageLogTimestamp(
                                      event.createdAt,
                                    ),
                                    style: AppTypography.bodyS,
                                  ),
                                  const SizedBox(height: 20),
                                  TextButton(
                                    onPressed: () => context.go(
                                      AppRoutes.taskDetail(
                                        widget.workspace,
                                        event.taskId,
                                      ),
                                    ),
                                    child: const Text(
                                      AppStrings.tasksXemTaskVaNhatKy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ))
                  : task == null
                  ? null
                  : MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        size: Size(box.maxWidth * 6 / 11, box.maxHeight),
                      ),
                      child:
                          task.status == TaskStatus.inReview &&
                              task.currentUpdateId != null
                          ? SubmissionReviewView(
                              key: ValueKey('${task.id}:${task.version}'),
                              workspaceId: widget.workspace,
                              taskId: task.id,
                              updateId: task.currentUpdateId!,
                            )
                          : TaskDetailView(
                              key: ValueKey('${task.id}:${task.version}'),
                              workspaceId: widget.workspace,
                              taskId: task.id,
                            ),
                    );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 5, child: list),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 6,
                    child:
                        details ??
                        const Align(
                          alignment: Alignment.topCenter,
                          child: PlannerPanel(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(AppStrings.tasksChonMotMucDeXemChiTiet),
                                SizedBox(height: 16),
                                Text(AppStrings.tasksXemTienDoMinhChungLyDo),
                              ],
                            ),
                          ),
                        ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (_, box) => box.maxHeight < 450
          ? SingleChildScrollView(child: SizedBox(height: 600, child: content))
          : content,
    );
  }
}
