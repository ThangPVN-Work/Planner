import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../view_models/submission_review_view_model.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../features/assets/presentation/widgets/upload_panel.dart';
import '../../../../features/task_updates/domain/entities/task_update.dart';
import '../../../../features/tasks/domain/entities/planner_task.dart';
import '../../../../features/tasks/domain/entities/task_status.dart';
import '../../../../features/tasks/presentation/widgets/task_description_reader.dart';
import '../../../../features/workspaces/domain/entities/workspace_member.dart';
import '../../../../features/workspaces/presentation/view_models/workspace_view_model.dart';
import '../../../../shared/presentation/formatters/date_time_formatter.dart';
import '../../../../shared/presentation/widgets/app_badge.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../shared/presentation/widgets/app_loading.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../domain/entities/evidence.dart';
import '../../domain/entities/submission_snapshot.dart';

/// Dedicated Immutable Submission Snapshot Reader & Reviewer Verdict screen
/// (`/workspaces/:workspaceId/tasks/:taskId/review/:updateId`).
class SubmissionReviewView extends ConsumerStatefulWidget {
  const SubmissionReviewView({
    super.key,
    required this.workspaceId,
    required this.taskId,
    required this.updateId,
  });

  final String workspaceId;
  final String taskId;
  final String updateId;

  @override
  ConsumerState<SubmissionReviewView> createState() =>
      _SubmissionReviewViewState();
}

class _SubmissionReviewViewState extends ConsumerState<SubmissionReviewView> {
  final _commentCtrl = TextEditingController();
  int _reopenProgress = 80;
  bool _loading = true;
  int _loadGeneration = 0;
  bool _submitting = false;
  Failure? _loadFailure;
  Failure? _submitFailure;
  PlannerTask? _task;
  TaskUpdate? _submissionUpdate;
  List<TaskReview> _reviews = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void didUpdateWidget(covariant SubmissionReviewView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspaceId != widget.workspaceId ||
        oldWidget.taskId != widget.taskId ||
        oldWidget.updateId != widget.updateId) {
      _loadGeneration++;
      _loading = true;
      _submitting = false;
      _submitFailure = null;
      _commentCtrl.clear();
      Future.microtask(_load);
    }
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final generation = ++_loadGeneration;
    final workspaceId = widget.workspaceId,
        taskId = widget.taskId,
        updateId = widget.updateId;
    setState(() {
      _loading = true;
      _loadFailure = null;
    });

    final result = await ref
        .read(submissionReviewViewModelProvider)
        .load(workspaceId: workspaceId, taskId: taskId, updateId: updateId);
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _loading = false;
      _loadFailure = result.failureOrNull;
      if (result.isSuccess) {
        _task = result.valueOrNull!.task;
        _submissionUpdate = result.valueOrNull!.submission;
        _reviews = result.valueOrNull!.reviews;
      }
    });
  }

  Future<void> _submitVerdict(ReviewVerdict verdict) async {
    final task = _task;
    if (task == null || _submitting) return;
    final updateId = widget.updateId;
    final comment = _commentCtrl.text.trim();
    if (comment.isEmpty) {
      setState(() {
        _submitFailure = const Failure(
          FailureCodes.validationFailed,
          AppStrings.taskReviewsVuiLongNhapNhanXetDanhGia,
        );
      });
      return;
    }

    setState(() {
      _submitting = true;
      _submitFailure = null;
    });

    final result = await ref
        .read(submissionReviewViewModelProvider)
        .decide(
          workspaceId: widget.workspaceId,
          taskId: widget.taskId,
          expectedVersion: task.version,
          updateId: widget.updateId,
          verdict: verdict,
          comment: comment,
          progress: verdict == ReviewVerdict.changesRequested
              ? _reopenProgress
              : null,
        );

    if (!mounted || widget.taskId != task.id || widget.updateId != updateId) {
      return;
    }
    switch (result) {
      case Success():
        _commentCtrl.clear();
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 112),
              content: Text(
                AppStrings.taskReviewsDaGhiNhanKetQuaReview(verdict.label),
              ),
            ),
          );
        }
      case Failed(:final failure):
        setState(() {
          _submitting = false;
          _submitFailure = failure;
        });
        if (failure.isConflict) await _load();
        return;
    }
    if (mounted) setState(() => _submitting = false);
  }

  Future<void> _requestChanges() async {
    final progress = TextEditingController(text: '$_reopenProgress');
    String? error;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (_, setDialog) => AlertDialog(
          title: const Text(AppStrings.taskReviewsYeuCauChinhSua),
          content: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(AppStrings.taskReviewsTraTaskVeInProgressVaGhi),
                  const SizedBox(height: 20),
                  TextField(
                    controller: progress,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: AppStrings.taskReviewsTienDoSauKhiTraVe0,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _commentCtrl,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: AppStrings.taskReviewsLyDoGhiChu,
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        error!,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(AppStrings.commonCancel),
            ),
            AppButton(
              label: AppStrings.taskReviewsYeuCauSua,
              onPressed: () {
                final value = int.tryParse(progress.text.trim());
                if (value == null ||
                    value < 0 ||
                    value > 99 ||
                    _commentCtrl.text.trim().isEmpty) {
                  setDialog(
                    () => error = AppStrings.taskReviewsNhapTienDo099VaLy,
                  );
                  return;
                }
                _reopenProgress = value;
                Navigator.pop(ctx, true);
              },
            ),
          ],
        ),
      ),
    );
    progress.dispose();
    if (confirmed == true && mounted) {
      await _submitVerdict(ReviewVerdict.changesRequested);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AppLoadingView(message: AppStrings.taskReviewsDangTaiBanNop);
    }
    if (_loadFailure != null) {
      return AppErrorView(failure: _loadFailure!, onRetry: _load);
    }
    final task = _task!,
        update = _submissionUpdate!,
        snapshot = update.snapshot;
    final user = ref.watch(sessionProvider).session;
    final members =
        ref.watch(workspaceMembersProvider(widget.workspaceId)).value ??
        const <WorkspaceMember>[];
    String name(String id) =>
        members.where((m) => m.id == id).firstOrNull?.displayName ??
        AppStrings.graphThanhVien;
    final current =
        task.status == TaskStatus.inReview && task.currentUpdateId == update.id;
    final self = snapshot?.assigneeIds.contains(user?.id) ?? false;
    final canDecide =
        current &&
        (user?.ownsWorkspace(widget.workspaceId) ?? false) &&
        !self &&
        snapshot != null;
    final phone = MediaQuery.sizeOf(context).width < 600;
    return Material(
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.all(phone ? 16 : 24),
              children: [
                Row(
                  children: [
                    Text(task.key, style: AppTypography.bodyS),
                    const SizedBox(width: 12),
                    AppPillBadge.status(statusApiValue: task.status.apiValue),
                    const Spacer(),
                    IconButton(
                      tooltip: AppStrings.taskReviewsVeChiTietTask,
                      onPressed: () => context.go(
                        AppRoutes.taskDetail(widget.workspaceId, task.id),
                      ),
                      icon: const PlannerSvgIcon(PlannerAssets.iconX, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(snapshot?.title ?? task.title, style: AppTypography.h3),
                const SizedBox(height: 24),
                Text(
                  AppStrings.taskReviewsNguoiThucHien(
                    snapshot?.assigneeIds.map(name).join(", ") ?? "—",
                  ),
                  style: AppTypography.bodyS,
                ),
                const SizedBox(height: 12),
                Text(
                  AppStrings.taskReviewsDeadline(
                    DateTimeFormatter.dayMonthYear(task.dueAt),
                  ),
                  style: AppTypography.bodyS,
                ),
                const SizedBox(height: 24),
                Text(AppStrings.taskReviewsMoTa, style: AppTypography.h4),
                const SizedBox(height: 16),
                if (snapshot != null)
                  TaskDescriptionReader(
                    document: snapshot.description,
                    imageBuilder: (asset, alt) => ResolvedTaskAssetImage(
                      workspaceId: widget.workspaceId,
                      taskId: task.id,
                      assetId: asset,
                      alt: alt,
                    ),
                  ),
                const SizedBox(height: 24),
                Text(
                  AppStrings.taskReviewsTienDo(update.progress),
                  style: AppTypography.h4,
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: update.progress / 100,
                  color: AppColors.tealPrimary,
                  backgroundColor: AppColors.tealBadgeBg,
                ),
                const SizedBox(height: 24),
                Text(AppStrings.taskReviewsMinhChung, style: AppTypography.h4),
                const SizedBox(height: 16),
                for (final evidence in update.evidence)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _EvidenceRow(
                      workspaceId: widget.workspaceId,
                      taskId: task.id,
                      evidence: evidence,
                      onOpenUrl: (url) => ref
                          .read(externalNavigationGatewayProvider)
                          .openExternalUrl(Uri.parse(url)),
                    ),
                  ),
                if (update.evidence.isEmpty)
                  const Text(AppStrings.taskReviewsKhongCoMinhChungTrongBanNop),
                const SizedBox(height: 16),
                Text(update.summary),
                const SizedBox(height: 12),
                Text(
                  AppStrings.formatSeparatedPair(
                    name(update.updaterId),
                    DateTimeFormatter.stageLogTimestamp(update.createdAt),
                  ),
                  style: AppTypography.bodyS,
                ),
                const SizedBox(height: 24),
                if (!current)
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: AppColors.canvasWarm,
                    child: Text(
                      task.status == TaskStatus.done
                          ? AppStrings.taskReviewsTaskDaHoanThanhBanNopDuoc
                          : AppStrings.taskReviewsDayLaBanNopLichSuCac,
                    ),
                  ),
                if (self && current)
                  const Text(
                    AppStrings.taskReviewsBanLaNguoiThucHienChoWorkspace,
                  ),
                if (_submitFailure != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      _submitFailure!.message,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
                const SizedBox(height: 24),
                ExpansionTile(
                  title: const Text(AppStrings.taskReviewsNhanXet),
                  children: [
                    TextField(
                      controller: _commentCtrl,
                      minLines: 2,
                      maxLines: 5,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        labelText: AppStrings.taskReviewsNhanXet,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: AppButton(
                        label: AppStrings.taskReviewsGuiNhanXet,
                        variant: AppButtonVariant.outline,
                        isLoading: _submitting,
                        onPressed: () => _submitVerdict(ReviewVerdict.comment),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  AppStrings.taskReviewsNhatKyDanhGia,
                  style: AppTypography.h4,
                ),
                const SizedBox(height: 16),
                for (final review in _reviews)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    color: AppColors.canvasWarm,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(review.verdict.label, style: AppTypography.labelM),
                        const SizedBox(height: 8),
                        Text(review.comment),
                        const SizedBox(height: 8),
                        Text(
                          AppStrings.formatSeparatedPair(
                            name(review.creatorId),
                            DateTimeFormatter.stageLogTimestamp(
                              review.createdAt,
                            ),
                          ),
                          style: AppTypography.bodyS,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.warmBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (canDecide) ...[
                    AppButton(
                      label: AppStrings.taskReviewsYeuCauSua,
                      variant: AppButtonVariant.outline,
                      isLoading: _submitting,
                      onPressed: _requestChanges,
                    ),
                    AppButton(
                      label: AppStrings.taskReviewsDuyetHoanThanh,
                      isLoading: _submitting,
                      onPressed: () {
                        if (_commentCtrl.text.trim().isEmpty) {
                          _commentCtrl.text =
                              AppStrings.taskReviewsDongYHoanThanhCongViec;
                        }
                        _submitVerdict(ReviewVerdict.approved);
                      },
                    ),
                  ] else
                    AppButton(
                      label: AppStrings.taskReviewsVeChiTietTask,
                      variant: AppButtonVariant.outline,
                      onPressed: () => context.go(
                        AppRoutes.taskDetail(widget.workspaceId, task.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EvidenceRow extends StatelessWidget {
  const _EvidenceRow({
    required this.workspaceId,
    required this.taskId,
    required this.evidence,
    required this.onOpenUrl,
  });

  final String workspaceId;
  final String taskId;
  final Evidence evidence;
  final ValueChanged<String> onOpenUrl;

  @override
  Widget build(BuildContext context) {
    return switch (evidence) {
      PullRequestEvidence(:final url, :final prNumber, :final repositoryId) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.tealSoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.tealPrimary),
          ),
          child: Row(
            children: [
              const PlannerSvgIcon(
                PlannerAssets.iconGitPullRequest,
                size: 16,
                color: AppColors.tealDeep,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.taskReviewsGithubPullRequest(
                    prNumber,
                    repositoryId,
                    url,
                  ),
                  style: AppTypography.labelM.copyWith(
                    color: AppColors.tealDeep,
                  ),
                ),
              ),
              AppButton(
                label: AppStrings.taskReviewsMoPr,
                variant: AppButtonVariant.outline,
                size: AppButtonSize.sm,
                svgIcon: PlannerAssets.iconExternalLink,
                onPressed: () => onOpenUrl(url),
              ),
            ],
          ),
        ),
      LinkEvidence(:final url) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.coolBorder),
        ),
        child: Row(
          children: [
            const PlannerSvgIcon(PlannerAssets.iconLink2, size: 15),
            const SizedBox(width: 8),
            Expanded(child: Text(url, style: AppTypography.bodyS)),
            AppButton(
              label: AppStrings.taskReviewsMoLink,
              variant: AppButtonVariant.outline,
              size: AppButtonSize.sm,
              onPressed: () => onOpenUrl(url),
            ),
          ],
        ),
      ),
      ImageEvidence(:final assetId) => ResolvedTaskAssetImage(
        workspaceId: workspaceId,
        taskId: taskId,
        assetId: assetId,
        alt: AppStrings.taskReviewsBangChungAnhNopBai,
      ),
    };
  }
}
