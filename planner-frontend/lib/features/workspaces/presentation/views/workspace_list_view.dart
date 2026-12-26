import 'package:planner_frontend/core/constants/workspace_defaults.dart';
import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/failure.dart';
import '../../../../shared/presentation/layout/content_constraints.dart';
import '../../../../shared/presentation/widgets/app_badge.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_empty_view.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../shared/presentation/widgets/app_loading.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../domain/entities/workspace.dart';
import '../view_models/workspace_view_model.dart';

class WorkspaceListView extends ConsumerWidget {
  const WorkspaceListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspacesAsync = ref.watch(accountWorkspacesProvider);
    final session = ref.watch(sessionProvider).session;

    if (MediaQuery.sizeOf(context).width >= 768) {
      return ListView(
        padding: const EdgeInsets.all(64),
        children: [
          Text(
            AppStrings.appWorkspaceCuaBan,
            style: AppTypography.h2.copyWith(fontSize: 32),
          ),
          const SizedBox(height: 24),
          Text(
            AppStrings.workspacesChonKhongGianDeTiepTucCong,
            style: AppTypography.bodyL,
          ),
          const SizedBox(height: 24),
          workspacesAsync.when(
            loading: () => const AppLoadingView(),
            error: (e, _) => TextButton(
              onPressed: () => ref.invalidate(accountWorkspacesProvider),
              child: const Text(AppStrings.commonRetry),
            ),
            data: (spaces) => Wrap(
              spacing: 24,
              runSpacing: 24,
              children: [
                for (final space in spaces)
                  Container(
                    width: 420,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.warmBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const PlannerSvgIcon(
                              PlannerAssets.iconUsers,
                              size: 24,
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.tealBadgeBg,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                (session?.ownsWorkspace(space.id) ?? false)
                                    ? AppStrings.commonOwner
                                    : AppStrings.commonMember,
                                style: AppTypography.labelS.copyWith(
                                  color: AppColors.tealDeep,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(space.name, style: AppTypography.h2),
                        const SizedBox(height: 16),
                        Text(
                          AppStrings.workspacesRepository(
                            space.taskPrefix,
                            space.repositories.length,
                          ),
                          style: AppTypography.bodyS,
                        ),
                        const SizedBox(height: 20),
                        AppButton(
                          label: AppStrings.workspacesMoWorkspace,
                          onPressed: () => context.go(
                            AppRoutes.workspaceTasks(
                              space.id,
                              view: TaskViewModes.kanban,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            children: [
              AppButton(
                label: AppStrings.workspacesTaoWorkspaceMoi,
                variant: AppButtonVariant.outline,
                onPressed: () => showCreateWorkspaceDialog(context, ref),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutes.join),
                child: const Text(AppStrings.workspacesThamGiaBangMa),
              ),
            ],
          ),
        ],
      );
    }
    return SingleChildScrollView(
      child: ContentConstraints(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.workspacesKhongGianLamViecWorkspaces,
                      style: AppTypography.h2,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.workspacesChonMotWorkspaceDeMoBangSprint,
                      style: AppTypography.bodyS.copyWith(fontSize: 13),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    AppButton(
                      label: AppStrings.workspacesNhapMaJoinCode,
                      variant: AppButtonVariant.outline,
                      svgIcon: PlannerAssets.iconUserPlus,
                      onPressed: () => context.go(AppRoutes.join),
                    ),
                    AppButton(
                      label: AppStrings.workspacesTaoWorkspaceMoi2,
                      svgIcon: PlannerAssets.iconPlus,
                      onPressed: () => showCreateWorkspaceDialog(context, ref),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            workspacesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 80),
                child: AppLoadingView(
                  message: AppStrings.workspacesDangTaiDanhSachWorkspace,
                ),
              ),
              error: (error, _) => AppErrorView(
                failure: error is Failure
                    ? error
                    : Failure(
                        FailureCodes.workspaceLoadFailed,
                        error.toString(),
                      ),
                onRetry: () => ref.invalidate(accountWorkspacesProvider),
              ),
              data: (workspaces) {
                if (workspaces.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: AppEmptyView(
                      title: AppStrings.workspacesChuaCoWorkspaceNao,
                      subtitle:
                          AppStrings.workspacesHayTaoWorkspaceDauTienChoNhom,
                      actionLabel: AppStrings.workspacesTaoWorkspaceDauTien2,
                      onAction: () => showCreateWorkspaceDialog(context, ref),
                    ),
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 960
                        ? 3
                        : constraints.maxWidth >= 620
                        ? 2
                        : 1;
                    final spacing = 18.0;
                    final cardWidth =
                        (constraints.maxWidth - spacing * (cols - 1)) / cols;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final ws in workspaces)
                          SizedBox(
                            width: cardWidth,
                            child: _WorkspaceCard(
                              workspace: ws,
                              isOwner: session?.ownsWorkspace(ws.id) ?? false,
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard({required this.workspace, required this.isOwner});

  final Workspace workspace;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.warmDivider),
      ),
      child: InkWell(
        onTap: () => context.go(AppRoutes.workspaceTasks(workspace.id)),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isOwner ? AppColors.creamSoft : AppColors.tealSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isOwner
                            ? AppColors.butterYellow
                            : AppColors.tealPrimary,
                      ),
                    ),
                    child: Text(
                      workspace.avatarLetter,
                      style: AppTypography.h3.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isOwner
                            ? AppColors.amberStrong
                            : AppColors.tealDark,
                      ),
                    ),
                  ),
                  const Spacer(),
                  AppPillBadge(
                    label: isOwner
                        ? AppStrings.workspacesWoOwner
                        : AppStrings.workspacesWmMember,
                    backgroundColor: isOwner
                        ? AppColors.coralBadgeBg
                        : AppColors.tealBadgeBg,
                    foregroundColor: isOwner
                        ? AppColors.coralDark
                        : AppColors.tealDeep,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                workspace.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.h3,
              ),
              const SizedBox(height: 4),
              Text(
                AppStrings.workspacesPrefixGithubRepos(
                  workspace.taskPrefix,
                  workspace.repositories.length,
                ),
                style: AppTypography.bodyS,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1),
              ),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: AppStrings.workspacesBangKanban,
                      size: AppButtonSize.sm,
                      svgIcon: PlannerAssets.iconKanban,
                      onPressed: () => context.go(
                        AppRoutes.workspaceTasks(
                          workspace.id,
                          view: TaskViewModes.kanban,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppButton(
                    label: AppStrings.workspacesCaiDat,
                    variant: AppButtonVariant.outline,
                    size: AppButtonSize.sm,
                    svgIcon: PlannerAssets.iconSettings,
                    onPressed: () =>
                        context.go(AppRoutes.workspaceSettings(workspace.id)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showCreateWorkspaceDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final nameCtrl = TextEditingController();
  final prefixCtrl = TextEditingController(text: WorkspaceDefaults.taskPrefix);

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => Consumer(
      builder: (context, ref, _) {
        final actionState = ref.watch(workspaceViewModelProvider);
        return AlertDialog(
          title: Text(
            AppStrings.workspacesTaoWorkspaceMoi2,
            style: AppTypography.h3,
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.workspacesTenWorkspace2,
                  style: AppTypography.labelM,
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    hintText: AppStrings.workspacesViDuAcmeCorpDev,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  AppStrings.workspacesMaTienToCongViecTaskPrefix,
                  style: AppTypography.labelM,
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: prefixCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: AppStrings.workspacesViDuPlnHoacTask210,
                  ),
                ),
                if (actionState.failure != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    actionState.failure!.message,
                    style: AppTypography.bodyS.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            AppButton(
              label: AppStrings.commonCancel,
              variant: AppButtonVariant.outline,
              onPressed: () {
                ref.read(workspaceViewModelProvider.notifier).clearError();
                Navigator.of(dialogContext).pop();
              },
            ),
            AppButton(
              label: AppStrings.workspacesTaoWorkspace2,
              isLoading: actionState.isBusy,
              onPressed: () async {
                final created = await ref
                    .read(workspaceViewModelProvider.notifier)
                    .createWorkspace(
                      name: nameCtrl.text,
                      taskPrefix: prefixCtrl.text,
                    );
                if (created != null && dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                  if (context.mounted) {
                    context.go(AppRoutes.workspaceTasks(created.id));
                  }
                }
              },
            ),
          ],
        );
      },
    ),
  );
}
