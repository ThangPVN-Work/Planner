import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planner_frontend/core/constants/task_view_modes.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/shell/planner_shell.dart';
import '../../../../app/theme/app_colors.dart';
import 'task_board_view.dart';

class TaskPane extends StatelessWidget {
  const TaskPane({super.key, required this.workspace, required this.child});
  final String workspace;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final uri = GoRouterState.of(context).uri;
    final size = MediaQuery.sizeOf(context);
    if (size.width < 860) {
      return PlannerShell(currentUri: uri, child: child);
    }
    final source = uri.queryParameters['from'] ?? TaskViewModes.kanban;
    final boardUri = Uri.parse(
      AppRoutes.workspaceTasks(workspace, view: source),
    );
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: PlannerShell(
                  currentUri: boardUri,
                  child: TaskBoardView(
                    workspaceId: workspace,
                    urlViewMode: source,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: GestureDetector(
              onTap: () =>
                  context.go(AppRoutes.workspaceTasks(workspace, view: source)),
              behavior: HitTestBehavior.opaque,
              child: const ColoredBox(color: Color(0x660F172A)),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 1460,
                    maxHeight: size.height * 0.95,
                  ),
                  child: Material(
                    elevation: 24,
                    shadowColor: const Color(0x3D0F172A),
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    color: AppColors.surface,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
