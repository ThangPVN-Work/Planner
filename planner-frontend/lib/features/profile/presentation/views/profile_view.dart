import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_avatar.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_confirm_dialog.dart';
import '../../../../shared/presentation/widgets/planner_page.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../../../tasks/presentation/view_models/task_board_view_model.dart';
import '../view_models/profile_view_model.dart';

class ProfileView extends ConsumerStatefulWidget {
  const ProfileView({super.key});
  @override
  ConsumerState<ProfileView> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<ProfileView> {
  final name = TextEditingController();
  String? account;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).session;
    if (session == null) return const SizedBox.shrink();
    if (account != session.id) {
      account = session.id;
      name.text = session.displayName;
    }
    final state = ref.watch(profileViewModelProvider),
        vm = ref.read(profileViewModelProvider.notifier);
    final spaces = ref.watch(accountWorkspacesProvider).value ?? [];
    final tasks = [
      for (final space in spaces)
        ...ref.watch(taskBoardViewModelProvider(space.id)).tasks,
    ].where((t) => t.assigneeIds.contains(session.id)).toList();
    final phone = MediaQuery.sizeOf(context).width < 600;
    return ListView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 16 : 24),
      children: [
        if (!phone) ...[
          Text(AppStrings.appHoSoCaNhan, style: AppTypography.h3),
          const SizedBox(height: 24),
        ],
        PlannerColumns(
          main: PlannerPanel(
            flatOnMobile: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppAvatar(label: session.displayName, size: 56),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(session.displayName, style: AppTypography.h4),
                          const SizedBox(height: 6),
                          Text(session.email, style: AppTypography.bodyS),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                plannerField(
                  AppStrings.profileTenHienThi,
                  TextField(
                    controller: name,
                    maxLength: 100,
                    onChanged: (_) => vm.markDirty(),
                    decoration: const InputDecoration(counterText: ''),
                  ),
                ),
                plannerField(
                  AppStrings.fieldGoogleEmail,
                  TextFormField(initialValue: session.email, readOnly: true),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  color: AppColors.tealBadgeBg,
                  child: Row(
                    children: [
                      const PlannerSvgIcon(PlannerAssets.iconGoogle, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(AppStrings.profileDangNhapBangGoogle),
                            Text(
                              AppStrings.profileEmailVaAnhDaiDienDuocDong,
                              style: AppTypography.bodyS,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (state.failure != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      state.failure!.message,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ),
                if (state.successMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      state.successMessage!,
                      style: const TextStyle(color: AppColors.tealDeep),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppButton(
                    label: AppStrings.profileLuuHoSo,
                    isLoading: state.isSaving,
                    onPressed: () => vm.saveDisplayName(name.text),
                  ),
                ),
                if (phone) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppButton(
                      label: AppStrings.profileCongViecCuaToi,
                      variant: AppButtonVariant.outline,
                      onPressed: spaces.isEmpty
                          ? null
                          : () => context.go(
                              AppRoutes.workspaceTasks(
                                spaces.first.id,
                                view: TaskViewModes.mine,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppButton(
                      label: AppStrings.profileDoiWorkspace,
                      variant: AppButtonVariant.outline,
                      onPressed: () => context.go(AppRoutes.workspaces),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () async {
                      final ok = await showAppConfirmDialog(
                        context,
                        title: AppStrings.profileDangXuat,
                        message: AppStrings.appBanCoMuonDangXuatKhoiPlanner,
                        confirmLabel: AppStrings.commonSignOut,
                      );
                      if (ok) {
                        await ref
                            .read(sessionProvider.notifier)
                            .signOutAndClearScope();
                      }
                    },
                    child: const Text(AppStrings.commonSignOut),
                  ),
                ),
              ],
            ),
          ),
          side: phone
              ? const SizedBox.shrink()
              : PlannerPanel(
                  muted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.appWorkspaceCuaBan,
                        style: AppTypography.h4,
                      ),
                      const SizedBox(height: 24),
                      for (final space in spaces)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(space.name, style: AppTypography.labelM),
                              const SizedBox(height: 8),
                              Text(
                                session.ownsWorkspace(space.id)
                                    ? AppStrings.commonOwner
                                    : AppStrings.commonMember,
                                style: AppTypography.bodyS,
                              ),
                            ],
                          ),
                        ),
                      AppButton(
                        label: AppStrings.appChuyenWorkspace,
                        variant: AppButtonVariant.outline,
                        onPressed: () => context.go(AppRoutes.workspaces),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        AppStrings.profileCongViecDangTheoDoi,
                        style: AppTypography.h4,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        AppStrings.profileTaskDuocGiaoTaskQuaHan(
                          tasks.length,
                          tasks
                              .where(
                                (t) => t.isOverdueAt(DateTime.now().toUtc()),
                              )
                              .length,
                        ),
                        style: AppTypography.bodyS,
                      ),
                      const SizedBox(height: 24),
                      if (spaces.isNotEmpty)
                        AppButton(
                          label: AppStrings.profileXemMyTasks,
                          variant: AppButtonVariant.ghost,
                          onPressed: () => context.go(
                            AppRoutes.workspaceTasks(
                              spaces.first.id,
                              view: TaskViewModes.mine,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 24),
        ExpansionTile(
          title: const Text(AppStrings.profileQuanLyPhienDangNhap),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: AppButton(
                label: AppStrings.profileDangXuatTrenTatCaThietBi,
                variant: AppButtonVariant.softDanger,
                isLoading: state.isRevokingSessions,
                onPressed: () async {
                  final ok = await showAppConfirmDialog(
                    context,
                    title: AppStrings.profileDangXuatMoiThietBi,
                    message: AppStrings.profileCacThietBiCanDangNhapLai,
                    confirmLabel: AppStrings.commonSignOut,
                  );
                  if (ok) await vm.revokeAllSessions();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
