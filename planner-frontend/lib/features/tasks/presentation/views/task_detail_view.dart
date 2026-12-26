import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../app/di/core_providers.dart';
import '../widgets/workflow_actions.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../features/assets/presentation/widgets/upload_panel.dart';
import '../../../../features/task_reviews/domain/entities/evidence.dart';
import '../../../../features/task_updates/presentation/widgets/task_update_tile.dart';
import '../../../../features/topics/presentation/view_models/topic_view_model.dart';
import '../../../../features/workspaces/domain/entities/workspace.dart';
import '../../../../features/workspaces/domain/entities/workspace_member.dart';
import '../../../../features/workspaces/presentation/view_models/workspace_view_model.dart';
import '../../../../shared/presentation/formatters/date_time_formatter.dart';
import '../../../../shared/presentation/widgets/app_badge.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_confirm_dialog.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../shared/presentation/widgets/app_loading.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_status.dart';
import '../view_models/task_detail_view_model.dart';
import '../view_models/task_board_view_model.dart';
import '../widgets/assignee_picker.dart';
import '../widgets/task_description_reader.dart';

/// Matches Figma `04 · Task Detail / Progress Update & PR Review Flow` (node `26:250` & `M04`).
class TaskDetailView extends ConsumerStatefulWidget {
  const TaskDetailView({
    super.key,
    required this.workspaceId,
    required this.taskId,
  });

  final String workspaceId;
  final String taskId;

  @override
  ConsumerState<TaskDetailView> createState() => _TaskDetailViewState();
}

class _TaskDetailViewState extends ConsumerState<TaskDetailView> {
  final _titleEditCtrl = TextEditingController();
  final _descEditCtrl = TextEditingController();
  final _progressSummaryCtrl = TextEditingController();
  final _evidenceUrlCtrl = TextEditingController();

  bool _editingContent = false;
  bool _hasUnsavedDraft = false;
  int? _draftProgress;
  bool _badPercent = false;
  final _evidenceKey = GlobalKey();
  bool _submissionSeeded = false;
  final _percent = TextEditingController();
  String _priority = 'low', _labels = '';
  String? _editTopic;
  DateTime? _editStart, _editDue;

  String? _selectedRepoId;
  final List<String> _pendingSubmissionAssetIds = [];

  @override
  void dispose() {
    _percent.dispose();
    _titleEditCtrl.dispose();
    _descEditCtrl.dispose();
    _progressSummaryCtrl.dispose();
    _evidenceUrlCtrl.dispose();
    super.dispose();
  }

  void _startEditing(PlannerTask task) {
    setState(() {
      _editingContent = true;
      _priority = task.priority;
      _editTopic = task.topicId;
      _editStart = task.startAt;
      _editDue = task.dueAt;
      _labels = task.labels.join(', ');
      _hasUnsavedDraft = false;
      _titleEditCtrl.text = task.title;
      _descEditCtrl.text = task.description.toPlainText(includeMentions: false);
    });
  }

  Future<void> _handleClose() async {
    if (_editingContent && _hasUnsavedDraft) {
      final discard = await showAppConfirmDialog(
        context,
        title: AppStrings.tasksBoThayDoiChuaLuu,
        message: AppStrings.tasksBanDangCoBanNhapTieuDe,
        confirmLabel: AppStrings.tasksBoNhapDong,
        destructive: true,
      );
      if (!discard || !mounted) return;
    }
    if (mounted) {
      context.go(
        AppRoutes.workspaceTasks(
          widget.workspaceId,
          view:
              GoRouterState.of(context).uri.queryParameters["from"] ??
              TaskViewModes.kanban,
        ),
      );
    }
  }

  List<Evidence> _parseEvidenceInput(Workspace? workspace) {
    final list = <Evidence>[
      for (final assetId in _pendingSubmissionAssetIds)
        ImageEvidence(assetId: assetId),
    ];

    final rawUrl = _evidenceUrlCtrl.text.trim();
    if (rawUrl.isNotEmpty) {
      final prMatch = RegExp(
        r'^https://github\.com/([^/]+/[^/]+)/pull/(\d+)',
        caseSensitive: false,
      ).firstMatch(rawUrl);

      if (prMatch != null) {
        final fullName = prMatch.group(1)!.toLowerCase();
        final prNumber = int.parse(prMatch.group(2)!);
        String? repoId = _selectedRepoId;
        if (workspace != null) {
          for (final r in workspace.repositories) {
            if (r.fullName.toLowerCase() == fullName) {
              repoId = r.githubId;
              break;
            }
          }
          repoId ??= workspace.repositories.isNotEmpty
              ? workspace.repositories.first.githubId
              : null;
        }
        if (repoId != null && repoId.isNotEmpty) {
          list.add(
            PullRequestEvidence(
              url: rawUrl,
              repositoryId: repoId,
              prNumber: prNumber,
            ),
          );
          return list;
        }
      }
      list.add(LinkEvidence(url: rawUrl));
    }
    return list;
  }

  Future<void> _showAssignDialog(
    PlannerTask task,
    List<WorkspaceMember> members,
    TaskDetailViewModel vm,
  ) async {
    final selected = {...task.assigneeIds};
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: Text(AppStrings.tasksCapNhatNguoiLam, style: AppTypography.h3),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: AssigneePicker(
              members: members,
              selectedIds: selected,
              onChanged: (next) => setModalState(() {
                selected
                  ..clear()
                  ..addAll(next);
              }),
            ),
          ),
          actions: [
            AppButton(
              label: AppStrings.commonCancel,
              variant: AppButtonVariant.outline,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            AppButton(
              label: AppStrings.tasksLuuNguoiLam,
              onPressed: () async {
                final ok = await vm.updateAssignees(
                  selected.toList(growable: false),
                );
                if (ok && ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = (workspaceId: widget.workspaceId, taskId: widget.taskId);
    final state = ref.watch(taskDetailViewModelProvider(scope)),
        vm = ref.read(taskDetailViewModelProvider(scope).notifier);
    if (state.isLoading) {
      return const AppLoadingView(
        message: AppStrings.tasksDangTaiChiTietCongViec,
      );
    }
    if (state.task == null || state.loadFailure != null) {
      return AppErrorView(failure: state.loadFailure!, onRetry: vm.load);
    }
    final task = state.task!, session = ref.watch(sessionProvider).session;
    final workspace = ref
        .watch(activeWorkspaceProvider(widget.workspaceId))
        .value;
    final members =
        ref.watch(workspaceMembersProvider(widget.workspaceId)).value ??
        const <WorkspaceMember>[];
    final membersById = {for (final m in members) m.id: m};
    final canEdit =
        task.capabilities?.canEdit ?? task.status.isEditableByPolicy;
    final canTrack = canEdit && task.assigneeIds.contains(session?.id);
    if (task.progress == 100 && !_submissionSeeded) {
      _submissionSeeded = true;
      _progressSummaryCtrl.text = state.updates.firstOrNull?.summary ?? "";
    }
    return Material(
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 12, 8),
            child: Row(
              children: [
                Expanded(child: Text(task.key, style: AppTypography.bodyS)),
                IconButton(
                  tooltip: AppStrings.tasksChiaSeLinkTask,
                  icon: const PlannerSvgIcon(PlannerAssets.iconLink2, size: 18),
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(
                        text: Uri.base
                            .resolve(
                              AppRoutes.taskDetail(widget.workspaceId, task.id),
                            )
                            .toString(),
                      ),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(AppStrings.tasksDaSaoChepLienKet),
                      ),
                    );
                  },
                ),
                IconButton(
                  tooltip: AppStrings.commonClose,
                  icon: const PlannerSvgIcon(PlannerAssets.iconX, size: 18),
                  onPressed: _handleClose,
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLeftColumn(
                    task: task,
                    workspace: workspace,
                    membersById: membersById,
                    canEdit: canEdit,
                    canTrackOrSubmit: canTrack,
                    progressValue: _draftProgress ?? task.progress,
                    detailState: state,
                    vm: vm,
                  ),
                  const SizedBox(height: 20),
                  WorkflowActions(
                    task: task,
                    owner: session?.ownsWorkspace(widget.workspaceId) ?? false,
                    user: session?.id ?? '',
                    vm: vm,
                  ),
                  if (task.currentUpdateId != null &&
                      (task.status == TaskStatus.inReview ||
                          task.status == TaskStatus.done))
                    AppButton(
                      label: task.status == TaskStatus.inReview
                          ? AppStrings.tasksMoBanNopDeDuyet
                          : AppStrings.tasksXemLaiBanDaNop,
                      variant: AppButtonVariant.outline,
                      onPressed: () => context.go(
                        AppRoutes.submissionReview(
                          widget.workspaceId,
                          task.id,
                          task.currentUpdateId!,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (canEdit)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.warmBorder)),
              ),
              child: SafeArea(
                top: false,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (MediaQuery.sizeOf(context).width >= 600)
                      AppButton(
                        label: AppStrings.tasksChinhSua,
                        variant: AppButtonVariant.outline,
                        onPressed: () => _startEditing(task),
                      ),
                    if (canTrack)
                      AppButton(
                        label: AppStrings.tasksChuanBiNopReview,
                        expand: MediaQuery.sizeOf(context).width < 600,
                        onPressed: () => _submitReview(task, workspace, vm),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _submitReview(
    PlannerTask task,
    Workspace? workspace,
    TaskDetailViewModel vm,
  ) async {
    if (task.status != TaskStatus.inProgress ||
        task.progress != 100 ||
        _badPercent ||
        (_draftProgress ?? task.progress) != 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.tasksHayLuuTienDo100TruocKhi)),
      );
      return;
    }
    final evidence = _parseEvidenceInput(workspace);
    if (evidence.isEmpty || _progressSummaryCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.tasksNhapGhiChuVaThemMinhChung),
        ),
      );
      final target = _evidenceKey.currentContext;
      if (target != null) {
        await Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
        );
      }
      return;
    }
    final ok = await vm.submitForReview(
      summary: _progressSummaryCtrl.text.trim(),
      evidence: evidence,
    );
    if (ok && mounted) {
      _evidenceUrlCtrl.clear();
      _progressSummaryCtrl.clear();
      setState(() {
        _pendingSubmissionAssetIds.clear();
        _draftProgress = null;
      });
    }
  }

  Widget _properties(
    PlannerTask task,
    Map<String, WorkspaceMember> members,
    TaskDetailViewModel vm,
  ) {
    final topic = ref
        .watch(workspaceTopicsProvider(widget.workspaceId))
        .value
        ?.where((t) => t.id == task.topicId)
        .firstOrNull;
    final canEdit = task.status.isEditableByPolicy;
    Widget row(String label, Widget value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 126, child: Text(label, style: AppTypography.bodyS)),
          Expanded(child: value),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppPillBadge.status(statusApiValue: task.status.apiValue),
            if (task.isOverdueAt(DateTime.now().toUtc()))
              const AppPillBadge(
                label: AppStrings.graphQuaHan,
                backgroundColor: AppColors.coralSoft,
                foregroundColor: AppColors.coralDark,
              ),
          ],
        ),
        const SizedBox(height: 16),
        row(
          AppStrings.tasksNguoiGiao,
          Text(
            members[task.creatorId]?.displayName ?? AppStrings.graphThanhVien,
            style: AppTypography.bodyS,
          ),
        ),
        row(
          AppStrings.tasksNguoiThucHien,
          InkWell(
            onTap: canEdit
                ? () => _showAssignDialog(task, members.values.toList(), vm)
                : null,
            child: Text(
              task.assigneeIds.isEmpty
                  ? AppStrings.tasksChuaPhanCong
                  : task.assigneeIds
                        .map(
                          (id) =>
                              members[id]?.displayName ??
                              AppStrings.graphThanhVien,
                        )
                        .join(', '),
              style: AppTypography.bodyS,
            ),
          ),
        ),
        row(
          AppStrings.fieldTopic,
          Text(
            topic?.title ?? AppStrings.tasksChuaCoTopic,
            style: AppTypography.bodyS,
          ),
        ),
        row(
          AppStrings.tasksUuTien,
          Text(
            priorities[task.priority] ?? task.priority,
            style: AppTypography.bodyS,
          ),
        ),
        row(
          AppStrings.fieldLabel,
          Text(
            task.labels.isEmpty
                ? AppStrings.commonUnavailable
                : task.labels.join(' · '),
            style: AppTypography.bodyS,
          ),
        ),
        row(
          AppStrings.authBatDau,
          Text(
            task.startAt == null
                ? AppStrings.commonUnavailable
                : DateTimeFormatter.dayMonthYear(task.startAt!),
            style: AppTypography.bodyS,
          ),
        ),
        row(
          AppStrings.fieldDeadline,
          Text(
            DateTimeFormatter.dayMonthYear(task.dueAt),
            style: AppTypography.bodyS.copyWith(
              color: task.isOverdueAt(DateTime.now().toUtc())
                  ? AppColors.coralDark
                  : AppColors.slateCharcoal,
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildLeftColumn({
    required PlannerTask task,
    required Workspace? workspace,
    required Map<String, WorkspaceMember> membersById,
    required bool canEdit,
    required bool canTrackOrSubmit,
    required int progressValue,
    required dynamic detailState,
    required TaskDetailViewModel vm,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title & Edit toggle
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _editingContent
                  ? TextField(
                      controller: _titleEditCtrl,
                      onChanged: (_) => _hasUnsavedDraft = true,
                      style: AppTypography.h3,
                      decoration: const InputDecoration(
                        labelText: AppStrings.tasksTieuDeCongViec,
                      ),
                    )
                  : Text(task.title, style: AppTypography.h3),
            ),
            if (canEdit && !_editingContent) ...[
              const SizedBox(width: 8),
              if (MediaQuery.sizeOf(context).width < 600)
                IconButton(
                  tooltip: AppStrings.tasksSuaNoiDung,
                  onPressed: () => _startEditing(task),
                  icon: const Icon(Icons.edit_outlined),
                )
              else
                AppButton(
                  label: AppStrings.tasksSuaNoiDung,
                  variant: AppButtonVariant.outline,
                  size: AppButtonSize.sm,
                  svgIcon: PlannerAssets.iconEdit3,
                  onPressed: () => _startEditing(task),
                ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        _properties(task, membersById, vm),

        // Description Box (`#FAF8F5`, Figma node `36:18`)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.canvasWarm,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.warmDivider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.tasksMoTaChiTiet,
                style: AppTypography.labelS.copyWith(
                  color: AppColors.slateSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              if (_editingContent) ...[
                DropdownButtonFormField<String?>(
                  initialValue: _editTopic,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: AppStrings.fieldTopic,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text(AppStrings.tasksChuaCoTopic),
                    ),
                    for (final topic
                        in ref
                                .watch(
                                  workspaceTopicsProvider(widget.workspaceId),
                                )
                                .value ??
                            [])
                      DropdownMenuItem(
                        value: topic.id,
                        child: Text(
                          topic.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() {
                    _editTopic = v;
                    _hasUnsavedDraft = true;
                  }),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: (_editStart ?? DateTime.now())
                              .toUtc()
                              .add(const Duration(hours: 7)),
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now().add(
                            const Duration(days: 1095),
                          ),
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            _editStart = DateTime.utc(
                              picked.year,
                              picked.month,
                              picked.day,
                            ).subtract(const Duration(hours: 7));
                            _hasUnsavedDraft = true;
                          });
                        }
                      },
                      child: Text(
                        AppStrings.tasksBatDau(
                          _editStart == null
                              ? AppStrings.tasksChonNgay
                              : DateTimeFormatter.dayMonthYear(_editStart!),
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        final now = DateTime.now();
                        final initial =
                            _editDue != null && _editDue!.isAfter(now)
                            ? _editDue!
                            : now.add(const Duration(days: 1));
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: initial.toUtc().add(
                            const Duration(hours: 7),
                          ),
                          firstDate: now,
                          lastDate: now.add(const Duration(days: 1095)),
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            _editDue = DateTime.utc(
                              picked.year,
                              picked.month,
                              picked.day,
                              16,
                              59,
                              59,
                            );
                            _hasUnsavedDraft = true;
                          });
                        }
                      },
                      child: Text(
                        AppStrings.taskReviewsDeadline(
                          DateTimeFormatter.dayMonthYear(
                            _editDue ?? task.dueAt,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  value: _priority,
                  items: [
                    for (final p in priorities.entries)
                      DropdownMenuItem(value: p.key, child: Text(p.value)),
                  ],
                  onChanged: (v) => setState(() => _priority = v!),
                ),
                TextFormField(
                  initialValue: _labels,
                  decoration: const InputDecoration(
                    labelText: AppStrings.fieldLabel,
                  ),
                  onChanged: (v) => _labels = v,
                ),
                TextField(
                  controller: _descEditCtrl,
                  minLines: 3,
                  maxLines: 7,
                  onChanged: (_) => _hasUnsavedDraft = true,
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppButton(
                      label: AppStrings.commonCancel,
                      variant: AppButtonVariant.outline,
                      size: AppButtonSize.sm,
                      onPressed: () => setState(() {
                        _editingContent = false;
                        _hasUnsavedDraft = false;
                      }),
                    ),
                    const SizedBox(width: 8),
                    AppButton(
                      label: AppStrings.commonSaveChanges,
                      size: AppButtonSize.sm,
                      isLoading: detailState.isSubmittingAction,
                      onPressed: () async {
                        final updatedDoc = task.description
                            .copyWithUpdatedContent(
                              plainText: _descEditCtrl.text,
                              mentions: task.description.mentions,
                              images: task.description.images,
                            );
                        var ok = await vm.saveTaskContent(
                          title: _titleEditCtrl.text,
                          dueAt:
                              _editDue != null &&
                                  !_editDue!.isAtSameMomentAs(task.dueAt)
                              ? _editDue
                              : null,
                          startAt: _editStart != task.startAt
                              ? _editStart
                              : null,
                          priority: _priority,
                          labels: _labels
                              .split(',')
                              .map((s) => s.trim())
                              .where((s) => s.isNotEmpty)
                              .toSet()
                              .toList(),
                          description: updatedDoc,
                        );
                        if (ok && _editTopic != task.topicId) {
                          final current = ref
                              .read(
                                taskDetailViewModelProvider((
                                  workspaceId: widget.workspaceId,
                                  taskId: task.id,
                                )),
                              )
                              .task!;
                          ok = await ref
                              .read(
                                taskBoardViewModelProvider(widget.workspaceId)
                                    .notifier,
                              )
                              .moveTask(
                                task: current,
                                topicId: _editTopic,
                                standalone: _editTopic == null,
                              );
                          await vm.load();
                        }
                        if (ok && mounted) {
                          setState(() {
                            _editingContent = false;
                            _hasUnsavedDraft = false;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ] else ...[
                TaskDescriptionReader(
                  document: task.description,
                  imageBuilder: (assetId, alt) => ResolvedTaskAssetImage(
                    workspaceId: widget.workspaceId,
                    taskId: task.id,
                    assetId: assetId,
                    alt: alt,
                  ),
                ),
                if (canEdit) ...[
                  const SizedBox(height: 10),
                  AssetUploadPanel(
                    workspaceId: widget.workspaceId,
                    taskId: task.id,
                    buttonLabel: AppStrings.tasksChenAnhVaoMoTa,
                    onAssetReady: (asset) async {
                      final nextDoc = task.description.appendImageBlock(
                        assetId: asset.id,
                        alt: asset.fileName,
                      );
                      await vm.saveTaskContent(description: nextDoc);
                    },
                  ),
                ],
              ],
            ],
          ),
        ),

        if (detailState.actionFailure != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              detailState.actionFailure!.message,
              style: AppTypography.bodyS.copyWith(color: AppColors.danger),
            ),
          ),
        ],

        const SizedBox(height: 16),

        Text(AppStrings.taskUpdatesCapNhatTienDo, style: AppTypography.h4),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: LinearProgressIndicator(
                value: progressValue / 100,
                color: AppColors.tealPrimary,
                backgroundColor: AppColors.tealBadgeBg,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              AppStrings.formatPercent(progressValue),
              style: AppTypography.bodyS,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (canTrackOrSubmit) ...[
          if (task.status == TaskStatus.inProgress) ...[
            TextField(
              controller: _percent,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: AppStrings.tasksTienDo,
                hintText: '$progressValue',
                errorText: _badPercent
                    ? AppStrings.tasksNhapSoNguyenTu0Den100
                    : null,
              ),
              onChanged: (raw) {
                final n = int.tryParse(raw.trim());
                setState(() {
                  _badPercent = n == null || n < 0 || n > 100;
                  if (!_badPercent) _draftProgress = n;
                });
              },
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _progressSummaryCtrl,
            minLines: 2,
            maxLines: 4,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: AppStrings.tasksGhiChuGiaiDoan,
              counterText: '',
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: task.status == TaskStatus.todo
                  ? AppStrings.taskUpdatesBatDauThucHien
                  : AppStrings.tasksLuuTienDo(progressValue),
              variant: AppButtonVariant.outline,
              isLoading: detailState.isSubmittingAction,
              onPressed: () async {
                if (_badPercent || _progressSummaryCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(AppStrings.tasksNhapTienDoHopLeVaGhi),
                    ),
                  );
                  return;
                }
                final ok = await vm.recordProgress(
                  progress: progressValue,
                  summary: _progressSummaryCtrl.text.trim(),
                );
                if (ok && mounted) {
                  if (progressValue < 100) _progressSummaryCtrl.clear();
                  _percent.clear();
                  setState(() => _draftProgress = null);
                }
              },
            ),
          ),
          TextButton(
            onPressed: () => context.go(
              '/workspaces/${widget.workspaceId}/tasks/${task.id}/progress',
            ),
            child: const Text(AppStrings.tasksMoTrangCapNhatTienDo),
          ),
        ],
        const SizedBox(height: 24),
        Text(
          AppStrings.taskReviewsMinhChung,
          key: _evidenceKey,
          style: AppTypography.h4,
        ),
        const SizedBox(height: 12),
        if (task.currentUpdateId != null)
          for (final evidence
              in ref
                      .watch(
                        taskDetailViewModelProvider((
                          workspaceId: widget.workspaceId,
                          taskId: task.id,
                        )),
                      )
                      .updates
                      .where((u) => u.id == task.currentUpdateId)
                      .firstOrNull
                      ?.evidence ??
                  <Evidence>[])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: switch (evidence) {
                ImageEvidence(:final assetId) => ResolvedTaskAssetImage(
                  workspaceId: widget.workspaceId,
                  taskId: task.id,
                  assetId: assetId,
                  alt: AppStrings.tasksMinhChungDaNop,
                ),
                LinkEvidence(:final url) ||
                PullRequestEvidence(:final url) => InkWell(
                  onTap: () => ref
                      .read(externalNavigationGatewayProvider)
                      .openExternalUrl(Uri.parse(url)),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    color: AppColors.canvasWarm,
                    child: Row(
                      children: [
                        const PlannerSvgIcon(PlannerAssets.iconLink2, size: 16),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            url,
                            style: AppTypography.bodyS.copyWith(
                              color: AppColors.tealDeep,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              },
            ),
        if (task.currentUpdateId == null)
          Text(
            AppStrings.tasksChuaCoLienKetHoacPrNao,
            style: AppTypography.bodyS,
          ),
        if (canTrackOrSubmit) ...[
          const SizedBox(height: 16),
          TextField(
            controller: _evidenceUrlCtrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: AppStrings.tasksThemLienKetPr,
              hintText: AppStrings.tasksHttps,
            ),
          ),
          const SizedBox(height: 12),
          AssetUploadPanel(
            workspaceId: widget.workspaceId,
            taskId: task.id,
            buttonLabel: AppStrings.tasksDinhKemAnhMinhChung,
            onAssetReady: (asset) =>
                setState(() => _pendingSubmissionAssetIds.add(asset.id)),
          ),
          if (_pendingSubmissionAssetIds.isNotEmpty)
            Text(
              AppStrings.tasksAnhSanSangDinhKem(
                _pendingSubmissionAssetIds.length,
              ),
              style: AppTypography.bodyS,
            ),
          if (progressValue == 100) ...[
            const SizedBox(height: 16),
            const Text(AppStrings.tasksLuu100RoiThemMinhChungVa),
            const SizedBox(height: 12),
            AppButton(
              label: AppStrings.tasksNopReview,
              variant: AppButtonVariant.accentYellow,
              isLoading: detailState.isSubmittingAction,
              onPressed: () => _submitReview(task, workspace, vm),
            ),
          ],
        ],
        const SizedBox(height: 24),

        // Stage Logs Timeline matching Figma node `36:34`
        Text(
          AppStrings.tasksLichSuCapNhatTienDoStage(detailState.updates.length),
          style: AppTypography.h4.copyWith(fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        if (detailState.updates.isEmpty)
          Text(
            AppStrings.tasksChuaCoBanGhiLichSuNao,
            style: AppTypography.bodyS,
          )
        else
          for (final item in detailState.updates)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TaskUpdateTile(
                update: item,
                updaterName:
                    membersById[item.updaterId]?.displayName ?? item.updaterId,
                onOpenSubmission: () => context.go(
                  AppRoutes.submissionReview(
                    widget.workspaceId,
                    task.id,
                    item.id,
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
