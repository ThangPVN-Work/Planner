import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../core/error/failure.dart';
import '../../../tasks/domain/entities/task_status.dart';
import '../../../tasks/presentation/view_models/task_board_view_model.dart';
import 'workspace_list_view.dart';

class DashboardView extends ConsumerWidget {
  const DashboardView({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(sessionProvider).session,
        spaces = ref.watch(accountWorkspacesProvider);
    final now = ref.read(clockProvider).serverNowUtc;
    return spaces.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorView(
        failure: error is Failure
            ? error
            : Failure(
                FailureCodes.loadFailed,
                AppStrings.workspacesKhongTaiDuocWorkspace,
              ),
        onRetry: () => ref.invalidate(accountWorkspacesProvider),
      ),
      data: (workspaces) {
        for (final space in workspaces) {
          ref
                  .read(taskBoardViewModelProvider(space.id).notifier)
                  .loadEntireWorkspace =
              true;
        }
        final states = [
          for (final space in workspaces)
            ref.watch(taskBoardViewModelProvider(space.id)),
        ];
        final tasks = states
            .expand((s) => s.tasks)
            .where((t) => t.assigneeIds.contains(account?.id))
            .toList();
        final pending = states
            .expand((s) => s.tasks)
            .where(
              (t) =>
                  account?.ownsWorkspace(t.workspaceId) == true &&
                  (t.status == TaskStatus.inReview || t.reopenRequest != null),
            )
            .length;
        return ListView(
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 600 ? 20 : 32,
          ),
          children: [
            Text(
              AppStrings.workspacesChaoNgayMoiTotLanh(
                account?.displayName.split(" ").first ??
                    AppStrings.workspacesBan,
              ),
              style: AppTypography.h2,
            ),
            const SizedBox(height: 24),
            Text(
              AppStrings.workspacesTongQuanCacWorkspaceVaCongViec,
              style: AppTypography.bodyM,
            ),
            const SizedBox(height: 24),
            LayoutBuilder(
              builder: (_, box) => Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final entry in {
                    AppStrings.navigationWorkspace: workspaces.length,
                    AppStrings.workspacesViecDuocGiao: tasks.length,
                    AppStrings.graphQuaHan: tasks
                        .where((t) => t.isOverdueAt(now))
                        .length,
                    AppStrings.tasksChoReview2: pending,
                  }.entries)
                    SizedBox(
                      width: box.maxWidth < 600
                          ? (box.maxWidth - 12) / 2
                          : (box.maxWidth - 36) / 4,
                      child: PlannerPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${entry.value}',
                              style: AppTypography.h2.copyWith(
                                color: AppColors.tealDeep,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(entry.key, style: AppTypography.bodyS),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                Text(AppStrings.appWorkspaceCuaBan, style: AppTypography.h3),
                AppButton(
                  label: AppStrings.workspacesTaoWorkspace,
                  variant: AppButtonVariant.outline,
                  onPressed: () => showCreateWorkspaceDialog(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (workspaces.isEmpty)
              PlannerPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.workspacesTaoKhongGianLamViecDauTien,
                      style: AppTypography.h3,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      AppStrings.workspacesTaoWorkspaceThemTopicVaBatDau,
                    ),
                    const SizedBox(height: 20),
                    AppButton(
                      label: AppStrings.workspacesTaoWorkspaceDauTien,
                      onPressed: () => showCreateWorkspaceDialog(context, ref),
                    ),
                    TextButton(
                      onPressed: () => context.go(AppRoutes.join),
                      child: const Text(
                        AppStrings.workspacesThamGiaBangMaHoacLoiMoi,
                      ),
                    ),
                  ],
                ),
              ),
            LayoutBuilder(
              builder: (_, box) => Wrap(
                spacing: 24,
                runSpacing: 24,
                children: [
                  for (final space in workspaces)
                    SizedBox(
                      width: box.maxWidth < 760
                          ? box.maxWidth
                          : (box.maxWidth - 24) / 2,
                      child: PlannerPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(space.name, style: AppTypography.h4),
                            const SizedBox(height: 16),
                            Text(
                              account?.ownsWorkspace(space.id) == true
                                  ? AppStrings.commonOwner
                                  : AppStrings.commonMember,
                              style: AppTypography.bodyS,
                            ),
                            const SizedBox(height: 16),
                            AppButton(
                              label: AppStrings.workspacesMoWorkspace,
                              onPressed: () => context.go(
                                AppRoutes.workspaceTasks(space.id),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text(AppStrings.profileCongViecCuaToi, style: AppTypography.h3),
            const SizedBox(height: 20),
            if (tasks.isEmpty)
              const Text(AppStrings.workspacesChuaCoCongViecDuocGiao),
            for (final task in tasks.take(8))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: AppColors.tealBadgeBg,
                  borderRadius: BorderRadius.circular(8),
                  child: ListTile(
                    title: Text(task.title),
                    leading: Text(task.key, style: AppTypography.labelS),
                    onTap: () => context.go(
                      AppRoutes.taskDetail(task.workspaceId, task.id),
                    ),
                  ),
                ),
              ),
            if (states.any((s) => s.failure != null))
              TextButton(
                onPressed: () {
                  for (final space in workspaces) {
                    ref
                        .read(taskBoardViewModelProvider(space.id).notifier)
                        .loadInitial();
                  }
                },
                child: const Text(AppStrings.workspacesTaiLaiCongViec),
              ),
          ],
        );
      },
    );
  }
}
