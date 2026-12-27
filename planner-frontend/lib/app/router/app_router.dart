import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../features/tasks/presentation/views/task_progress_view.dart';
import '../../features/tasks/presentation/views/task_pane.dart';
import '../../features/auth/presentation/views/welcome_view.dart';
import '../../features/workspaces/presentation/views/dashboard_view.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../features/admin/presentation/views/user_admin_view.dart';
import '../../features/auth/presentation/views/auth_gate_view.dart';
import '../../features/auth/presentation/views/login_view.dart';
import '../../features/github_integrations/presentation/views/github_callback_view.dart';
import '../../features/graph/presentation/views/workspace_graph_view.dart';
import '../../features/profile/presentation/views/profile_view.dart';
import '../../features/task_reviews/presentation/views/submission_review_view.dart';
import '../../features/tasks/presentation/views/create_task_view.dart';
import '../../features/tasks/presentation/views/task_board_view.dart';
import '../../features/tasks/presentation/views/task_detail_view.dart';
import '../../features/workspaces/presentation/views/join_workspace_view.dart';
import '../../features/workspaces/presentation/views/workspace_list_view.dart';
import '../../features/workspaces/presentation/views/workspace_settings_view.dart';
import '../../shared/presentation/widgets/app_button.dart';
import '../../shared/presentation/widgets/app_error_view.dart';
import '../di/core_providers.dart';
import '../di/session_provider.dart';
import '../shell/planner_shell.dart';
import '../theme/app_colors.dart';
import 'app_routes.dart';
import 'auth_redirect.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshListenable();
  ref.listen<SessionState>(sessionProvider, (_, _) => refreshNotifier.ping());
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.welcome,
    refreshListenable: refreshNotifier,
    redirect: (context, state) => computeAuthRedirect(
      sessionState: ref.read(sessionProvider),
      routerState: state,
      pendingStore: ref.read(pendingDestinationStoreProvider),
    ),
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.canvasWarm,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppErrorView(
              title: AppStrings.appTrangKhongTonTai404,
              failure: Failure(
                FailureCodes.resourceNotFound,
                AppStrings.appDuongDanBanTruyCapKhongTon,
                statusCode: 404,
              ),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: AppStrings.appVeDanhSachWorkspace,
              onPressed: () => context.go(AppRoutes.workspaces),
            ),
          ],
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.authGate,
        builder: (_, _) => const AuthCheckingView(),
      ),
      GoRoute(path: AppRoutes.welcome, builder: (_, _) => const WelcomeView()),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: AppRoutes.suspended,
        builder: (context, state) => const SuspendedAccountView(),
      ),
      GoRoute(
        path: '/session-error',
        builder: (context, state) => const SessionBootstrapErrorView(),
      ),
      GoRoute(
        path: AppRoutes.acceptInvitation,
        builder: (context, state) => const AcceptInvitationView(),
      ),
      GoRoute(
        path: AppRoutes.githubCallback,
        builder: (context, state) => GithubCallbackView(
          stateParam: state.uri.queryParameters['state'],
          installationId:
              state.uri.queryParameters['installation_id'] ??
              state.uri.queryParameters['installationId'],
        ),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            PlannerShell(currentUri: state.uri, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (_, _) => const DashboardView(),
          ),
          GoRoute(
            path: AppRoutes.workspaces,
            builder: (context, state) => const WorkspaceListView(),
          ),
          GoRoute(
            path: AppRoutes.join,
            builder: (context, state) => const JoinWorkspaceView(),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (context, state) => const ProfileView(),
          ),
          GoRoute(
            path: AppRoutes.adminUsers,
            builder: (context, state) => const UserAdminView(),
          ),
          GoRoute(
            path: '/workspaces/:workspaceId/tasks',
            builder: (context, state) => TaskBoardView(
              workspaceId: state.pathParameters['workspaceId']!,
              urlViewMode: state.uri.queryParameters['view'],
              urlTopicId: state.uri.queryParameters['topicId'],
              urlQuery: state.uri.queryParameters['q'],
              urlOverdueOnly: state.uri.queryParameters['overdue'] == 'true',
            ),
          ),
          GoRoute(
            path: '/workspaces/:workspaceId/graph',
            builder: (context, state) => WorkspaceGraphView(
              workspaceId: state.pathParameters['workspaceId']!,
            ),
          ),
          GoRoute(
            path: '/workspaces/:workspaceId/tasks/:taskId/progress',
            builder: (_, state) => TaskProgressView(
              key: ValueKey(state.uri.path),
              workspaceId: state.pathParameters['workspaceId']!,
              taskId: state.pathParameters['taskId']!,
            ),
          ),
          // Specific `/tasks/new` route MUST precede `:taskId`!
          GoRoute(
            path: '/workspaces/:workspaceId/tasks/new',
            builder: (context, state) => CreateTaskView(
              key: ValueKey(state.uri.path),
              workspaceId: state.pathParameters['workspaceId']!,
              initialTopicId: state.uri.queryParameters['topicId'],
            ),
          ),
          GoRoute(
            path: '/workspaces/:workspaceId/repositories',
            builder: (context, state) => WorkspaceManagementView(
              workspaceId: state.pathParameters['workspaceId']!,
              initialTab: WorkspaceManagementTab.repositories,
            ),
          ),
          GoRoute(
            path: '/workspaces/:workspaceId/integrations/github',
            builder: (context, state) => WorkspaceManagementView(
              workspaceId: state.pathParameters['workspaceId']!,
              initialTab: WorkspaceManagementTab.repositories,
            ),
          ),
          GoRoute(
            path: '/workspaces/:workspaceId/members',
            builder: (context, state) => WorkspaceManagementView(
              workspaceId: state.pathParameters['workspaceId']!,
              initialTab: WorkspaceManagementTab.members,
            ),
          ),
          GoRoute(
            path: '/workspaces/:workspaceId/settings',
            builder: (context, state) => WorkspaceManagementView(
              workspaceId: state.pathParameters['workspaceId']!,
              initialTab: WorkspaceManagementTab.generalAndSecurity,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/tasks/:taskId',
        builder: (context, state) => TaskPane(
          workspace: state.pathParameters['workspaceId']!,
          child: TaskDetailView(
            key: ValueKey(state.uri.path),
            workspaceId: state.pathParameters['workspaceId']!,
            taskId: state.pathParameters['taskId']!,
          ),
        ),
      ),
      GoRoute(
        path: '/workspaces/:workspaceId/tasks/:taskId/review/:updateId',
        builder: (context, state) => TaskPane(
          workspace: state.pathParameters['workspaceId']!,
          child: SubmissionReviewView(
            workspaceId: state.pathParameters['workspaceId']!,
            taskId: state.pathParameters['taskId']!,
            updateId: state.pathParameters['updateId']!,
          ),
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

final class _RouterRefreshListenable extends ChangeNotifier {
  void ping() => notifyListeners();
}
