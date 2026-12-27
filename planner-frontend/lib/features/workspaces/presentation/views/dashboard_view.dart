import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/failure.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';
import 'workspace_list_view.dart';

class DashboardView extends ConsumerWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(sessionProvider).session;
    final spaces = ref.watch(accountWorkspacesProvider);
    return spaces.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorView(
        failure: error is Failure
            ? error
            : const Failure(
                FailureCodes.loadFailed,
                AppStrings.workspacesKhongTaiDuocWorkspace,
              ),
        onRetry: () => ref.invalidate(accountWorkspacesProvider),
      ),
      data: (workspaces) {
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
              )
            else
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
                              const SizedBox(height: 12),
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
          ],
        );
      },
    );
  }
}
