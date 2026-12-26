import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';

class PlannerPanel extends StatelessWidget {
  const PlannerPanel({
    super.key,
    required this.child,
    this.muted = false,
    this.flatOnMobile = false,
  });
  final Widget child;
  final bool muted, flatOnMobile;
  @override
  Widget build(BuildContext context) =>
      flatOnMobile && MediaQuery.sizeOf(context).width < 600
      ? child
      : Material(
          color: muted ? AppColors.canvasWarm : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: muted
                ? BorderSide.none
                : const BorderSide(color: AppColors.warmBorder),
          ),
          child: Padding(
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 600 ? 16 : 24,
            ),
            child: child,
          ),
        );
}

class WorkspaceSettingsTabs extends StatelessWidget {
  const WorkspaceSettingsTabs({
    super.key,
    required this.workspace,
    required this.selected,
  });
  final String workspace, selected;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final entry in {
          'general': AppStrings.appCaiDatChung,
          'members': AppStrings.graphThanhVien,
          'repositories': AppStrings.navigationRepositories,
          TaskViewModes.topics: AppStrings.topicsTopicLabel,
        }.entries)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: selected == entry.key
                    ? AppColors.tealBadgeBg
                    : null,
                foregroundColor: selected == entry.key
                    ? AppColors.tealDeep
                    : AppColors.slateBody,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              onPressed: () => context.go(switch (entry.key) {
                'general' => AppRoutes.workspaceSettings(workspace),
                'members' => AppRoutes.workspaceMembers(workspace),
                'repositories' => AppRoutes.workspaceRepositories(workspace),
                _ => AppRoutes.workspaceTasks(
                  workspace,
                  view: TaskViewModes.topics,
                ),
              }),
              child: Text(entry.value),
            ),
          ),
      ],
    ),
  );
}

class PlannerColumns extends StatelessWidget {
  const PlannerColumns({
    super.key,
    required this.main,
    required this.side,
    this.mainFlex = 3,
    this.sideFlex = 2,
  });
  final Widget main, side;
  final int mainFlex, sideFlex;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => box.maxWidth < 820
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [main, const SizedBox(height: 24), side],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: mainFlex, child: main),
              const SizedBox(width: 24),
              Expanded(flex: sideFlex, child: side),
            ],
          ),
  );
}

Widget plannerField(String label, Widget field) => Padding(
  padding: const EdgeInsets.only(bottom: 20),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: AppTypography.bodyS),
      const SizedBox(height: 8),
      field,
    ],
  ),
);
