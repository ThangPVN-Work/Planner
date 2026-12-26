import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/tasks/domain/entities/task_status.dart';
import '../../features/tasks/presentation/view_models/task_board_view_model.dart';
import '../../features/tasks/presentation/view_models/task_tools_providers.dart';
import '../../features/workspaces/presentation/view_models/workspace_view_model.dart';
import '../../shared/presentation/widgets/app_confirm_dialog.dart';
import '../../shared/presentation/widgets/planner_svg_icon.dart';
import '../di/core_providers.dart';
import '../di/session_provider.dart';
import '../router/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'workspace_navigation.dart';

class PlannerShell extends ConsumerWidget {
  const PlannerShell({
    super.key,
    required this.currentUri,
    required this.child,
  });
  final Uri currentUri;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).session;
    final spaces = ref.watch(accountWorkspacesProvider).value ?? [];
    final workspace = WorkspaceNavigation.extractWorkspaceId(currentUri);
    final active = spaces.where((s) => s.id == workspace).firstOrNull;
    final phone = MediaQuery.sizeOf(context).width < 768;
    final small = MediaQuery.sizeOf(context).width < 1100;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final short = MediaQuery.sizeOf(context).height < 500;
    final profile = currentUri.path == AppRoutes.profile;
    final navWorkspace = workspace ?? (profile ? spaces.firstOrNull?.id : null);
    final mode = profile
        ? TaskViewModes.mine
        : currentUri.queryParameters['view'] ?? TaskViewModes.kanban;
    final isBoard = currentUri.path.endsWith('/tasks');
    final owner =
        workspace != null && (user?.ownsWorkspace(workspace) ?? false);
    final state = workspace == null
        ? null
        : ref.watch(taskBoardViewModelProvider(workspace));
    final tasks = state?.tasks ?? [];
    final pending = tasks
        .where(
          (t) => t.status == TaskStatus.inReview || t.reopenRequest != null,
        )
        .length;
    final notices = workspace == null
        ? 0
        : (ref.watch(notificationsProvider(workspace)).value ?? [])
              .where((n) => !n.read)
              .length;
    final modes = {
      TaskViewModes.kanban: AppStrings.navigationBoard,
      TaskViewModes.list: AppStrings.navigationList,
      TaskViewModes.calendar: AppStrings.navigationCalendar,
      TaskViewModes.gantt: AppStrings.navigationGantt,
      TaskViewModes.mine: AppStrings.navigationMyTasks,
      TaskViewModes.queue: owner
          ? AppStrings.appTrungTamDuyet
          : AppStrings.appYeuCauCuaToi,
    };
    final workspaceTitle = active?.name ?? AppStrings.appName;
    void go(String view) {
      if (navWorkspace != null) {
        context.go(AppRoutes.workspaceTasks(navWorkspace, view: view));
      }
    }

    Future<void> logout() async {
      final ok = await showAppConfirmDialog(
        context,
        title: AppStrings.appDangXuatTaiKhoan,
        message: AppStrings.appBanCoMuonDangXuatKhoiPlanner,
        confirmLabel: AppStrings.commonSignOut,
      );
      if (ok) await ref.read(sessionProvider.notifier).signOutAndClearScope();
    }

    final menu = <String, String>{
      AppRoutes.dashboard: AppStrings.navigationDashboard,
      AppRoutes.workspaces: AppStrings.appWorkspaceCuaBan,
      if (workspace != null) ...{
        AppRoutes.workspaceSettings(workspace): AppStrings.appCaiDatChung,
        AppRoutes.workspaceMembers(workspace): AppStrings.appThanhVienQuyen,
        AppRoutes.workspaceRepositories(workspace):
            AppStrings.navigationRepositories,
        AppRoutes.workspaceTasks(workspace, view: TaskViewModes.topics):
            AppStrings.topicsTopicLabel,
        for (final item in modes.entries)
          AppRoutes.workspaceTasks(workspace, view: item.key): item.value,
        AppRoutes.workspaceTasks(workspace, view: TaskViewModes.notifications):
            AppStrings.appThongBao,
        if (owner)
          AppRoutes.workspaceTasks(workspace, view: TaskViewModes.importTasks):
              AppStrings.appImportTask,
      },
      AppRoutes.join: AppStrings.navigationJoinWorkspace,
      AppRoutes.profile: AppStrings.appHoSoCaNhan,
      if (user?.isAdmin ?? false)
        AppRoutes.adminUsers: AppStrings.appQuanLyNguoiDung,
      'logout': AppStrings.commonSignOut,
    };
    Widget settings() => PopupMenuButton<String>(
      tooltip: AppStrings.appQuanLyWorkspace,
      icon: const PlannerSvgIcon(PlannerAssets.iconSettings, size: 22),
      onSelected: (v) {
        if (v == 'logout') {
          logout();
        } else {
          context.go(v);
        }
      },
      itemBuilder: (_) => [
        for (final entry in menu.entries)
          PopupMenuItem(value: entry.key, child: Text(entry.value)),
      ],
    );
    Widget account() => PopupMenuButton<String>(
      tooltip: AppStrings.appTaiKhoan,
      onSelected: (v) {
        if (v == 'logout') {
          logout();
        } else {
          context.go(v);
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: AppRoutes.profile,
          child: Text(AppStrings.appHoSoCaNhan),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: Text(AppStrings.commonSignOut),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.tealBadgeBg,
          child: Text(
            user?.displayName.trim().isNotEmpty == true
                ? user!.displayName.trim()[0]
                : AppStrings.appP,
            style: AppTypography.labelM,
          ),
        ),
      ),
    );
    Widget bell() => IconButton(
      tooltip: AppStrings.appThongBao,
      onPressed: workspace == null
          ? null
          : () => go(TaskViewModes.notifications),
      icon: Badge(
        isLabelVisible: notices > 0,
        label: Text('$notices'),
        child: const PlannerSvgIcon(PlannerAssets.iconBell, size: 22),
      ),
    );
    Widget chooser() => PopupMenuButton<String>(
      tooltip: AppStrings.appChuyenWorkspace,
      onSelected: context.go,
      itemBuilder: (_) => [
        for (final space in spaces)
          PopupMenuItem(
            value: AppRoutes.workspaceTasks(space.id),
            child: Text(space.name),
          ),
        const PopupMenuItem(
          value: AppRoutes.workspaces,
          child: Text(AppStrings.appWorkspaceCuaBan),
        ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PlannerSvgIcon(PlannerAssets.mascotPip30, size: 28),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              workspaceTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.h4,
            ),
          ),
          const SizedBox(width: 8),
          const PlannerSvgIcon(PlannerAssets.iconChevronDown, size: 16),
        ],
      ),
    );
    final banner = ref.watch(demoModeProvider)
        ? Container(
            color: AppColors.butterBannerBg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const PlannerSvgIcon(
                  PlannerAssets.iconZap,
                  size: 14,
                  color: AppColors.amberBannerText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    small
                        ? AppStrings.appDemoDuLieuMau
                        : AppStrings.appCheDoDemoMauDuLieuXem,
                    style: AppTypography.labelS.copyWith(
                      color: AppColors.amberBannerText,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(sessionProvider.notifier).signOutAndClearScope(),
                  child: const Text(AppStrings.appThoatDemo),
                ),
              ],
            ),
          )
        : const SizedBox.shrink();
    PreferredSizeWidget? appBar;
    if (phone) {
      final title = workspace == null
          ? (currentUri.path == AppRoutes.profile
                ? AppStrings.appHoSoCaNhan
                : currentUri.path == AppRoutes.workspaces
                ? AppStrings.navigationWorkspace
                : AppStrings.appName)
          : isBoard &&
                (mode == TaskViewModes.kanban || mode == TaskViewModes.list)
          ? workspaceTitle
          : isBoard
          ? ({
                  ...modes,
                  TaskViewModes.topics: AppStrings.topicsTopicLabel,
                  TaskViewModes.importTasks: AppStrings.appImportTask,
                  TaskViewModes.notifications: AppStrings.appThongBao,
                }[mode] ??
                workspaceTitle)
          : currentUri.path.contains('/review/')
          ? AppStrings.appDuyetCongViec
          : currentUri.path.endsWith('/new')
          ? AppStrings.appTaoTaskMoi
          : currentUri.path.contains('/tasks/')
          ? AppStrings.appChiTietTask
          : workspaceTitle;
      appBar = AppBar(
        backgroundColor: AppColors.tealPrimary,
        leading:
            isBoard &&
                (mode == TaskViewModes.kanban || mode == TaskViewModes.list)
            ? Padding(
                padding: const EdgeInsets.all(14),
                child: const PlannerSvgIcon(
                  PlannerAssets.mascotPip30,
                  size: 28,
                ),
              )
            : IconButton(
                tooltip: AppStrings.commonBack,
                icon: const PlannerSvgIcon(
                  PlannerAssets.iconChevronLeft,
                  size: 22,
                ),
                onPressed: () => context.go(
                  workspace == null
                      ? AppRoutes.dashboard
                      : AppRoutes.workspaceTasks(workspace),
                ),
              ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.h4,
        ),
        actions: [if (workspace != null) bell(), settings()],
      );
    }
    final bottom =
        phone &&
            navWorkspace != null &&
            (isBoard || profile) &&
            !keyboard &&
            !short
        ? SafeArea(
            top: false,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.warmBorder)),
              ),
              child: Row(
                children: [
                  for (final item in [
                    (
                      TaskViewModes.kanban,
                      AppStrings.navigationBoard,
                      PlannerAssets.iconKanban,
                    ),
                    (
                      TaskViewModes.list,
                      AppStrings.navigationList,
                      PlannerAssets.iconList,
                    ),
                    (
                      TaskViewModes.calendar,
                      AppStrings.appLich,
                      PlannerAssets.iconCalendar,
                    ),
                    (
                      TaskViewModes.mine,
                      AppStrings.appCaNhan,
                      PlannerAssets.iconUser,
                    ),
                  ])
                    Expanded(
                      child: Material(
                        color: mode == item.$1
                            ? AppColors.tealBadgeBg
                            : AppColors.surface,
                        child: InkWell(
                          onTap: () => go(item.$1),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PlannerSvgIcon(
                                  item.$3,
                                  size: 22,
                                  color: mode == item.$1
                                      ? AppColors.tealDeep
                                      : AppColors.slateBody,
                                ),
                                const SizedBox(height: 6),
                                Text(item.$2, style: AppTypography.labelS),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          )
        : null;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: appBar,
      bottomNavigationBar: bottom,
      body: SafeArea(
        top: !phone,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!phone)
              Container(
                height: 66,
                color: workspace == null
                    ? AppColors.surface
                    : AppColors.tealPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    if (workspace == null) ...[
                      const PlannerSvgIcon(PlannerAssets.mascotPip30, size: 28),
                      const SizedBox(width: 12),
                      Text(AppStrings.appName, style: AppTypography.h4),
                      const SizedBox(width: 24),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.slateCharcoal,
                        ),
                        onPressed: () => context.go(AppRoutes.dashboard),
                        child: const Text(AppStrings.navigationDashboard),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.slateCharcoal,
                        ),
                        onPressed: () => context.go(AppRoutes.workspaces),
                        child: const Text(AppStrings.navigationWorkspace),
                      ),
                      const Spacer(),
                      account(),
                    ] else ...[
                      if (!small) ...[
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.slateCharcoal,
                          ),
                          onPressed: () => context.go(AppRoutes.workspaces),
                          child: const Text(AppStrings.navigationWorkspace),
                        ),
                        const Text(' / '),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: chooser(),
                        ),
                      ),
                      if (!small)
                        Text(
                          AppStrings.appThanhVien2(
                            ref
                                    .watch(workspaceMembersProvider(workspace))
                                    .value
                                    ?.length ??
                                0,
                          ),
                          style: AppTypography.bodyS,
                        ),
                      if (owner && !small)
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.slateCharcoal,
                          ),
                          onPressed: () => go(TaskViewModes.queue),
                          child: Text(AppStrings.appTrungTamDuyet2(pending)),
                        ),
                      if (owner)
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.slateCharcoal,
                          ),
                          onPressed: () => go(TaskViewModes.importTasks),
                          child: const Text(AppStrings.appImportTask),
                        ),
                      bell(),
                      settings(),
                      account(),
                    ],
                  ],
                ),
              ),
            if (!phone && workspace != null && !short)
              Container(
                height: 56,
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final entry in modes.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: mode == entry.key && isBoard
                                ? AppColors.tealBadgeBg
                                : null,
                            foregroundColor: mode == entry.key && isBoard
                                ? AppColors.tealDeep
                                : AppColors.slateBody,
                          ),
                          onPressed: () => go(entry.key),
                          child: Text(entry.value),
                        ),
                      ),
                  ],
                ),
              ),
            banner,
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
