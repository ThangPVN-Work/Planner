import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import 'task_board_view.dart';

class TaskPane extends StatelessWidget {
  const TaskPane({super.key, required this.workspace, required this.child});
  final String workspace;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 1000) return child;
    final source =
        GoRouterState.of(context).uri.queryParameters['from'] ??
        TaskViewModes.kanban;
    return Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: TaskBoardView(workspaceId: workspace, urlViewMode: source),
          ),
        ),
        Positioned.fill(
          child: GestureDetector(
            onTap: () =>
                context.go(AppRoutes.workspaceTasks(workspace, view: source)),
            behavior: HitTestBehavior.opaque,
            child: const ColoredBox(color: Color(0x08000000)),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: 520,
            child: Material(
              elevation: 0,
              shape: const Border(
                left: BorderSide(color: AppColors.warmBorder),
              ),
              color: AppColors.surface,
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}
