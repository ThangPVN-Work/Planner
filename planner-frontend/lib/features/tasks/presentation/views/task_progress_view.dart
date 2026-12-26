import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';
import '../../domain/entities/task_status.dart';
import '../view_models/task_detail_view_model.dart';

class TaskProgressView extends ConsumerStatefulWidget {
  const TaskProgressView({
    super.key,
    required this.workspaceId,
    required this.taskId,
  });
  final String workspaceId, taskId;
  @override
  ConsumerState<TaskProgressView> createState() => _ProgressState();
}

class _ProgressState extends ConsumerState<TaskProgressView> {
  final percent = TextEditingController(), note = TextEditingController();
  bool seeded = false;
  String? error;
  @override
  void dispose() {
    percent.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = (workspaceId: widget.workspaceId, taskId: widget.taskId);
    final state = ref.watch(taskDetailViewModelProvider(scope)),
        vm = ref.read(taskDetailViewModelProvider(scope).notifier);
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.loadFailure != null || state.task == null) {
      return AppErrorView(failure: state.loadFailure!, onRetry: vm.load);
    }
    final task = state.task!;
    if (!seeded) {
      seeded = true;
      percent.text = '${task.progress}';
    }
    final n = int.tryParse(percent.text.trim()),
        valid = n != null && n >= 0 && n <= 100;
    final assigned =
        task.assigneeIds.contains(ref.watch(sessionProvider).session?.id) &&
        task.status.isEditableByPolicy;
    void setPercent(int value) {
      setState(() => percent.text = '${value.clamp(0, 100)}');
    }

    Future<void> save() async {
      if (!valid || !assigned) return;
      if (note.text.trim().isEmpty) {
        setState(() => error = AppStrings.tasksVuiLongNhapGhiChuGiaiDoan);
        return;
      }
      setState(() => error = null);
      bool ok = true;
      if (task.status == TaskStatus.todo) {
        ok = await vm.recordProgress(progress: 0, summary: note.text.trim());
      }
      if (ok && (task.status != TaskStatus.todo || n != 0)) {
        ok = await vm.recordProgress(progress: n, summary: note.text.trim());
      }
      if (ok && context.mounted) {
        note.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.tasksDaLuuTienDoVaNhatKy)),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
            ),
            children: [
              Text(AppStrings.tasksCapNhatTienDo, style: AppTypography.h2),
              const SizedBox(height: 20),
              Text(
                AppStrings.formatSeparatedPair(task.key, task.title),
                style: AppTypography.bodyS,
              ),
              const SizedBox(height: 24),
              PlannerColumns(
                main: PlannerPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(AppStrings.tasksTienDoMoi, style: AppTypography.h3),
                      const SizedBox(height: 20),
                      const Text(AppStrings.tasksGiaTriTu0Den100Luu),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          IconButton(
                            tooltip: AppStrings.tasksGiamTienDo,
                            onPressed: assigned
                                ? () => setPercent((n ?? 0) - 1)
                                : null,
                            icon: const Icon(Icons.remove),
                          ),
                          SizedBox(
                            width: 160,
                            child: TextField(
                              controller: percent,
                              enabled: assigned,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: AppStrings.tasksTienDo,
                                errorText: valid
                                    ? null
                                    : AppStrings.tasksNhapSoNguyen0100,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: AppStrings.tasksTangTienDo,
                            onPressed: assigned
                                ? () => setPercent((n ?? 0) + 1)
                                : null,
                            icon: const Icon(Icons.add),
                          ),
                          Chip(
                            label: Text(
                              AppStrings.tasksFormatted7(
                                task.progress,
                                valid ? n : "—",
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Slider(
                        value: (valid ? n : task.progress).toDouble(),
                        min: 0,
                        max: 100,
                        divisions: 100,
                        label: percent.text,
                        onChanged: assigned
                            ? (v) => setPercent(v.round())
                            : null,
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final value in [25, 50, 65, 100])
                            ChoiceChip(
                              label: Text(AppStrings.formatPercent(value)),
                              selected: n == value,
                              onSelected: assigned
                                  ? (_) => setPercent(value)
                                  : null,
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      plannerField(
                        AppStrings.tasksGhiChuGiaiDoan2,
                        TextField(
                          controller: note,
                          readOnly: !assigned,
                          maxLines: 4,
                          maxLength: 2000,
                        ),
                      ),
                      if (error != null)
                        Text(
                          error!,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      if (state.actionFailure != null)
                        Text(
                          state.actionFailure!.message,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      PlannerPanel(
                        muted: true,
                        child: Text(
                          assigned
                              ? AppStrings.tasksCapNhatSeDuocGhiVaoNhat
                              : AppStrings.tasksChiNguoiDuocGiaoMoiCoThe,
                        ),
                      ),
                    ],
                  ),
                ),
                side: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PlannerPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            AppStrings.formatSeparatedPair(
                              task.key,
                              task.status.englishLabel,
                            ),
                            style: AppTypography.bodyS,
                          ),
                          const SizedBox(height: 20),
                          Text(task.title, style: AppTypography.h3),
                          const SizedBox(height: 20),
                          LinearProgressIndicator(value: task.progress / 100),
                          const SizedBox(height: 12),
                          Text(
                            AppStrings.formatPercent(task.progress),
                            style: AppTypography.bodyS,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    PlannerPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.tasksNhatKyHoatDong,
                            style: AppTypography.h3,
                          ),
                          const SizedBox(height: 20),
                          for (final update in state.updates.take(4))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Text(
                                AppStrings.tasksFormatted8(
                                  update.progress,
                                  update.summary,
                                ),
                              ),
                            ),
                        ],
                      ),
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
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.warmBorder)),
          ),
          child: SafeArea(
            top: false,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 12,
              runSpacing: 8,
              children: [
                AppButton(
                  label: AppStrings.commonCancel,
                  variant: AppButtonVariant.outline,
                  onPressed: () => context.go(
                    AppRoutes.taskDetail(widget.workspaceId, task.id),
                  ),
                ),
                if (task.progress == 100)
                  AppButton(
                    label: AppStrings.tasksThemMinhChungVaNopReview,
                    onPressed: () => context.go(
                      AppRoutes.taskDetail(widget.workspaceId, task.id),
                    ),
                  ),
                AppButton(
                  label: AppStrings.tasksLuuTienDo2,
                  isLoading: state.isSubmittingAction,
                  onPressed: assigned && valid ? save : null,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
