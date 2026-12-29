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
import '../../../../core/error/result.dart';
import '../../../../features/assets/presentation/widgets/upload_panel.dart';
import '../../../../features/task_reviews/domain/entities/evidence.dart';
import '../../../../features/task_updates/presentation/widgets/task_update_tile.dart';
import '../../../../features/topics/presentation/topic_colors.dart';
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
import '../../domain/task_label_parser.dart';
import '../../domain/entities/task_status.dart';
import '../view_models/task_detail_view_model.dart';
import '../view_models/task_board_view_model.dart';
import '../widgets/assignee_picker.dart';
import '../widgets/disnote_editor_panel.dart';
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
  final _labelsCtrl = TextEditingController();
  final _editorCtrl = DisNoteEditorController();
  final _progressSummaryCtrl = TextEditingController();
  final _evidenceUrlCtrl = TextEditingController();

  bool _editingContent = false;
  String? _seededEditTaskId;
  bool _hasUnsavedDraft = false;
  bool _isSeedingDraft = false;
  int? _draftProgress;
  bool _badPercent = false;
  final _evidenceKey = GlobalKey();
  bool _submissionSeeded = false;
  final _percent = TextEditingController();
  String _priority = 'low';
  String? _editTopic;
  DateTime? _editStart, _editDue;

  String? _selectedRepoId;
  final List<String> _pendingSubmissionAssetIds = [];

  @override
  void dispose() {
    _percent.dispose();
    _titleEditCtrl.dispose();
    _labelsCtrl.dispose();
    _editorCtrl.dispose();
    _progressSummaryCtrl.dispose();
    _evidenceUrlCtrl.dispose();
    super.dispose();
  }

  void _seedDraft(PlannerTask task, {required bool notifyEditor}) {
    _isSeedingDraft = true;
    try {
      _editingContent = true;
      _priority = priorities.containsKey(task.priority) ? task.priority : 'low';
      _editTopic = task.topicId;
      _editStart = task.startAt;
      _editDue = task.dueAt;
      _labelsCtrl.text = formatTaskHashtags(task.labels);
      _titleEditCtrl.text = task.title;
      _editorCtrl.loadFromDocument(task.description, notify: notifyEditor);
      _hasUnsavedDraft = false;
    } finally {
      _isSeedingDraft = false;
    }
  }

  void _startEditing(PlannerTask task) {
    setState(() {
      _seedDraft(task, notifyEditor: true);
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
    if (state.loadFailure != null) {
      return AppErrorView(failure: state.loadFailure!, onRetry: vm.load);
    }
    if (state.task == null) {
      return const AppLoadingView(
        message: AppStrings.tasksDangTaiChiTietCongViec,
      );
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
    if (canEdit && _seededEditTaskId != task.id) {
      _seededEditTaskId = task.id;
      _seedDraft(task, notifyEditor: false);
    } else if (!canEdit && _editingContent) {
      _editingContent = false;
    }
    if (task.progress == 100 && !_submissionSeeded) {
      _submissionSeeded = true;
      _progressSummaryCtrl.text = state.updates.firstOrNull?.summary ?? "";
    }
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
          if (canEdit && _editingContent && !state.isSubmittingAction) {
            _saveEdits(task, vm);
          }
        },
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () {
          if (canEdit && _editingContent && !state.isSubmittingAction) {
            _saveEdits(task, vm);
          }
        },
      },
      child: Material(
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
                    icon: const PlannerSvgIcon(
                      PlannerAssets.iconLink2,
                      size: 18,
                    ),
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(
                          text: Uri.base
                              .resolve(
                                AppRoutes.taskDetail(
                                  widget.workspaceId,
                                  task.id,
                                ),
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
              child: LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth >= 780;
                  final sidebar = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WorkflowActions(
                        task: task,
                        owner:
                            session?.ownsWorkspace(widget.workspaceId) ?? false,
                        user: session?.id ?? '',
                        vm: vm,
                      ),
                      if (task.currentUpdateId != null &&
                          (task.status == TaskStatus.inReview ||
                              task.status == TaskStatus.done)) ...[
                        const SizedBox(height: 12),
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
                      const SizedBox(height: 16),
                      _propertiesSidebar(
                        task: task,
                        members: membersById,
                        canEdit: canEdit,
                        vm: vm,
                      ),
                      const Divider(height: 28, color: AppColors.warmDivider),
                      _buildProgressAndEvidence(
                        task: task,
                        workspace: workspace,
                        membersById: membersById,
                        canTrackOrSubmit: canTrack,
                        progressValue: _draftProgress ?? task.progress,
                        detailState: state,
                        vm: vm,
                      ),
                    ],
                  );

                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(32, 12, 28, 28),
                            child: _buildLeftColumn(
                              task: task,
                              workspace: workspace,
                              membersById: membersById,
                              canEdit: canEdit,
                              canTrackOrSubmit: canTrack,
                              progressValue: _draftProgress ?? task.progress,
                              detailState: state,
                              vm: vm,
                              showInlineProperties: false,
                              showInlineProgress: false,
                            ),
                          ),
                        ),
                        Container(
                          width: 340,
                          decoration: BoxDecoration(
                            color: AppColors.canvasWarm.withValues(alpha: 0.45),
                            border: const Border(
                              left: BorderSide(color: AppColors.warmBorder),
                            ),
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(20),
                            child: sidebar,
                          ),
                        ),
                      ],
                    );
                  }

                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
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
                          showInlineProperties: true,
                          showInlineProgress: true,
                        ),
                        const SizedBox(height: 20),
                        WorkflowActions(
                          task: task,
                          owner:
                              session?.ownsWorkspace(widget.workspaceId) ??
                              false,
                          user: session?.id ?? '',
                          vm: vm,
                        ),
                        if (task.currentUpdateId != null &&
                            (task.status == TaskStatus.inReview ||
                                task.status == TaskStatus.done)) ...[
                          const SizedBox(height: 12),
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
                      ],
                    ),
                  );
                },
              ),
            ),
            if (canEdit || canTrack)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.warmBorder)),
                ),
                child: SafeArea(
                  top: false,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (canEdit && _editingContent && _hasUnsavedDraft)
                        AppButton(
                          label: AppStrings.commonCancel,
                          variant: AppButtonVariant.outline,
                          onPressed: state.isSubmittingAction
                              ? null
                              : () => setState(() {
                                  _seedDraft(task, notifyEditor: true);
                                }),
                        ),
                      if (canEdit && _editingContent)
                        AppButton(
                          label: AppStrings.commonSaveChanges,
                          isLoading: state.isSubmittingAction,
                          onPressed: () => _saveEdits(task, vm),
                        ),
                      if (canTrack)
                        AppButton(
                          label: AppStrings.tasksChuanBiNopReview,
                          variant: canEdit && _editingContent
                              ? AppButtonVariant.outline
                              : AppButtonVariant.primary,
                          onPressed: () => _submitReview(task, workspace, vm),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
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

  Widget _propertiesSidebar({
    required PlannerTask task,
    required Map<String, WorkspaceMember> members,
    required bool canEdit,
    required TaskDetailViewModel vm,
  }) {
    final loadedTopics =
        ref.watch(workspaceTopicsProvider(widget.workspaceId)).value ??
        const [];
    final activeTopicId = _editingContent ? _editTopic : task.topicId;
    final activeTopic = loadedTopics
        .where((t) => t.id == activeTopicId)
        .firstOrNull;
    final activeTopicPalette = activeTopic != null
        ? (topicColors[activeTopic.color] ?? topicColors['teal']!)
        : null;
    final activePriority = _editingContent ? _priority : task.priority;
    final activeStart = _editingContent ? _editStart : task.startAt;
    final activeDue = _editingContent ? (_editDue ?? task.dueAt) : task.dueAt;

    Widget propertyRow(String label, Widget value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: AppTypography.bodyS.copyWith(
                color: AppColors.slateSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: value),
        ],
      ),
    );

    Widget interactiveValue({required Widget child, VoidCallback? onTap}) =>
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            hoverColor: AppColors.tealBadgeBg.withValues(alpha: 0.45),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: child,
            ),
          ),
        );

    Future<void> pickStartDate() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: (activeStart ?? DateTime.now()).toUtc().add(
          const Duration(hours: 7),
        ),
        firstDate: DateTime(2000),
        lastDate: DateTime.now().add(const Duration(days: 1095)),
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
    }

    Future<void> pickDueDate() async {
      final now = DateTime.now();
      final initial = activeDue.isAfter(now)
          ? activeDue
          : now.add(const Duration(days: 1));
      final picked = await showDatePicker(
        context: context,
        initialDate: initial.toUtc().add(const Duration(hours: 7)),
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
    }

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
        const SizedBox(height: 14),
        propertyRow(
          AppStrings.tasksNguoiGiao,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(
              members[task.creatorId]?.displayName ?? AppStrings.graphThanhVien,
              style: AppTypography.bodyS,
            ),
          ),
        ),
        propertyRow(
          AppStrings.tasksNguoiThucHien,
          interactiveValue(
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
              style: AppTypography.bodyS.copyWith(
                color: task.assigneeIds.isEmpty
                    ? AppColors.slatePlaceholder
                    : AppColors.slateCharcoal,
              ),
            ),
          ),
        ),
        propertyRow(
          AppStrings.fieldTopic,
          canEdit && _editingContent
              ? PopupMenuButton<String>(
                  tooltip: AppStrings.fieldTopic,
                  offset: const Offset(0, 36),
                  onSelected: (value) => setState(() {
                    _editTopic = value == '__none' ? null : value;
                    _hasUnsavedDraft = true;
                  }),
                  itemBuilder: (_) => [
                    PopupMenuItem<String>(
                      value: '__none',
                      height: 36,
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.slateMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              AppStrings.tasksChuaCoTopic,
                              style: AppTypography.bodyS.copyWith(
                                fontWeight: activeTopicId == null
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final topic in loadedTopics)
                      PopupMenuItem<String>(
                        value: topic.id,
                        height: 36,
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color:
                                    (topicColors[topic.color] ??
                                            topicColors['teal']!)
                                        .$3,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                topic.title,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyS.copyWith(
                                  fontWeight: activeTopicId == topic.id
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        if (activeTopicPalette != null) ...[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: activeTopicPalette.$3,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            activeTopic?.title ?? AppStrings.tasksChuaCoTopic,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyS.copyWith(
                              color: activeTopic == null
                                  ? AppColors.slatePlaceholder
                                  : AppColors.slateCharcoal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Text(
                    activeTopic?.title ?? AppStrings.tasksChuaCoTopic,
                    style: AppTypography.bodyS,
                  ),
                ),
        ),
        propertyRow(
          AppStrings.tasksUuTien,
          canEdit && _editingContent
              ? PopupMenuButton<String>(
                  tooltip: AppStrings.tasksUuTien,
                  offset: const Offset(0, 36),
                  onSelected: (value) => setState(() {
                    _priority = value;
                    _hasUnsavedDraft = true;
                  }),
                  itemBuilder: (_) => [
                    for (final entry in priorities.entries)
                      PopupMenuItem<String>(
                        value: entry.key,
                        height: 36,
                        child: Text(
                          entry.value,
                          style: AppTypography.bodyS.copyWith(
                            fontWeight: activePriority == entry.key
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: entry.key == 'urgent'
                                ? AppColors.coralDark
                                : AppColors.slateCharcoal,
                          ),
                        ),
                      ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Text(
                      priorities[activePriority] ?? activePriority,
                      style: AppTypography.bodyS.copyWith(
                        color: activePriority == 'urgent'
                            ? AppColors.coralDark
                            : AppColors.slateCharcoal,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Text(
                    priorities[activePriority] ?? activePriority,
                    style: AppTypography.bodyS,
                  ),
                ),
        ),
        propertyRow(
          AppStrings.authBatDau,
          interactiveValue(
            onTap: canEdit && _editingContent ? pickStartDate : null,
            child: Text(
              activeStart == null
                  ? AppStrings.tasksChonNgay
                  : DateTimeFormatter.dayMonthYear(activeStart),
              style: AppTypography.bodyS.copyWith(
                color: activeStart == null
                    ? AppColors.slatePlaceholder
                    : AppColors.slateCharcoal,
              ),
            ),
          ),
        ),
        propertyRow(
          AppStrings.fieldDeadline,
          interactiveValue(
            onTap: canEdit && _editingContent ? pickDueDate : null,
            child: Text(
              DateTimeFormatter.dayMonthYear(activeDue),
              style: AppTypography.bodyS.copyWith(
                color: task.isOverdueAt(DateTime.now().toUtc())
                    ? AppColors.coralDark
                    : AppColors.slateCharcoal,
              ),
            ),
          ),
        ),
        propertyRow(
          AppStrings.fieldLabel,
          canEdit && _editingContent
              ? TextField(
                  controller: _labelsCtrl,
                  style: AppTypography.bodyS,
                  onChanged: (_) => setState(() => _hasUnsavedDraft = true),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    hintText: AppStrings.tasksChonHoacTaoLabelPhanCachBang,
                    hintStyle: AppTypography.bodyS.copyWith(
                      color: AppColors.slatePlaceholder,
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Text(
                    task.labels.isEmpty
                        ? AppStrings.commonUnavailable
                        : formatTaskHashtags(task.labels),
                    style: AppTypography.bodyS,
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _saveEdits(PlannerTask task, TaskDetailViewModel vm) async {
    final staged = _editorCtrl.stagedImages;
    final uploadedMap = <String, String>{};
    if (staged.isNotEmpty) {
      final boardVm = ref.read(
        taskBoardViewModelProvider(widget.workspaceId).notifier,
      );
      for (final item in staged) {
        final up = await boardVm.uploadTaskAsset(
          taskId: task.id,
          fileName: item.file.fileName,
          mimeType: item.file.mimeType,
          bytes: item.file.bytes,
        );
        switch (up) {
          case Success(:final value):
            uploadedMap[item.blockId] = value;
          case Failed(:final failure):
            if (mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(failure.message)));
            }
            return;
        }
      }
    }
    final parsedLabels = parseTaskLabels(_labelsCtrl.text);
    if (parsedLabels.length > kMaxTaskLabels) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.tasksLabelQuaGioiHan(kMaxTaskLabels)),
        ),
      );
      return;
    }
    if (parsedLabels.any((l) => l.length > kMaxTaskLabelLength)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.tasksLabelQuaDai(kMaxTaskLabelLength)),
        ),
      );
      return;
    }
    final updatedDoc = _editorCtrl.buildDocument(
      existingId: task.description.id,
      mentions: task.description.mentions,
      uploadedAssetIdsByBlockId: uploadedMap,
    );
    var ok = await vm.saveTaskContent(
      title: _titleEditCtrl.text,
      dueAt: _editDue != null && !_editDue!.isAtSameMomentAs(task.dueAt)
          ? _editDue
          : null,
      startAt: _editStart != task.startAt ? _editStart : null,
      priority: _priority,
      labels: parsedLabels,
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
          .task;
      if (current != null) {
        ok = await ref
            .read(taskBoardViewModelProvider(widget.workspaceId).notifier)
            .moveTask(
              task: current,
              topicId: _editTopic,
              standalone: _editTopic == null,
            );
        await vm.load();
      }
    }
    if (ok && mounted) {
      final latestTask =
          ref
              .read(
                taskDetailViewModelProvider((
                  workspaceId: widget.workspaceId,
                  taskId: task.id,
                )),
              )
              .task ??
          task;
      setState(() {
        _seedDraft(latestTask, notifyEditor: false);
        _editingContent = latestTask.status.isEditableByPolicy;
        _hasUnsavedDraft = false;
      });
    }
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
    required bool showInlineProperties,
    required bool showInlineProgress,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title (click directly to edit inline like Notion/Jira)
        _editingContent
            ? TextField(
                controller: _titleEditCtrl,
                onChanged: (_) {
                  if (!_hasUnsavedDraft) {
                    setState(() => _hasUnsavedDraft = true);
                  }
                },
                style: AppTypography.h2,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  hintText: AppStrings.tasksTieuDeCongViec,
                ),
              )
            : MouseRegion(
                cursor: canEdit
                    ? SystemMouseCursors.text
                    : SystemMouseCursors.basic,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: canEdit ? () => _startEditing(task) : null,
                  child: SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(task.title, style: AppTypography.h2),
                    ),
                  ),
                ),
              ),
        const SizedBox(height: 14),
        if (showInlineProperties) ...[
          _propertiesSidebar(
            task: task,
            members: membersById,
            canEdit: canEdit,
            vm: vm,
          ),
          const SizedBox(height: 14),
        ],

        // Description (clean flat Notion/Jira style without nested boxes)
        if (_editingContent)
          DisNoteEditorPanel(
            controller: _editorCtrl,
            flat: true,
            onChanged: () {
              if (!_isSeedingDraft && !_hasUnsavedDraft) {
                setState(() => _hasUnsavedDraft = true);
              }
            },
            existingImageBuilder: (assetId, alt) => ResolvedTaskAssetImage(
              workspaceId: widget.workspaceId,
              taskId: task.id,
              assetId: assetId,
              alt: alt,
              compact: true,
            ),
          )
        else
          MouseRegion(
            cursor: canEdit
                ? SystemMouseCursors.text
                : SystemMouseCursors.basic,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: canEdit ? () => _startEditing(task) : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: 260,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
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
                      const SizedBox(height: 8),
                      IgnorePointer(
                        ignoring: canEdit,
                        child: TaskDescriptionReader(
                          document: task.description,
                          imageBuilder: (assetId, alt) =>
                              ResolvedTaskAssetImage(
                                workspaceId: widget.workspaceId,
                                taskId: task.id,
                                assetId: assetId,
                                alt: alt,
                              ),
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
                  ),
                ),
              ),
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

        if (showInlineProgress) ...[
          const SizedBox(height: 18),
          _buildProgressAndEvidence(
            task: task,
            workspace: workspace,
            membersById: membersById,
            canTrackOrSubmit: canTrackOrSubmit,
            progressValue: progressValue,
            detailState: detailState,
            vm: vm,
          ),
        ],
      ],
    );
  }

  Widget _buildProgressAndEvidence({
    required PlannerTask task,
    required Workspace? workspace,
    required Map<String, WorkspaceMember> membersById,
    required bool canTrackOrSubmit,
    required int progressValue,
    required dynamic detailState,
    required TaskDetailViewModel vm,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.taskUpdatesCapNhatTienDo, style: AppTypography.h4),
        const SizedBox(height: 12),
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
        const SizedBox(height: 20),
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
