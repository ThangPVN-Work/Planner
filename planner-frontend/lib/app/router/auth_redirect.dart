import 'package:go_router/go_router.dart';

import '../di/session_provider.dart';
import 'app_routes.dart';
import 'pending_destination.dart';

String? computeAuthRedirect({
  required SessionState sessionState,
  required GoRouterState routerState,
  required PendingDestinationStore pendingStore,
}) {
  final uri = routerState.uri;
  final path = uri.path;

  // Capture invitation fragment `#token=...` immediately & scrub it from address bar!
  if (path == AppRoutes.acceptInvitation && uri.fragment.isNotEmpty) {
    pendingStore.captureInvitationFragment(uri.fragment);
    return AppRoutes.acceptInvitation;
  }

  // Legacy convenience redirect `/workspaces/:id/board` -> `/workspaces/:id/tasks`
  final segments = uri.pathSegments;
  if (segments.length == 3 &&
      segments[0] == 'workspaces' &&
      segments[2] == 'board') {
    return AppRoutes.workspaceTasks(segments[1]);
  }

  final onAuthGate = path == AppRoutes.authGate;
  final onWelcome = path == AppRoutes.welcome;
  final onLogin = path == AppRoutes.login;
  final onSuspended = path == AppRoutes.suspended;
  final onBootstrapError = path == '/session-error';

  switch (sessionState.phase) {
    case SessionPhase.initializing:
    case SessionPhase.bootstrapping:
      if (!onAuthGate && !onLogin && !onSuspended && !onBootstrapError) {
        pendingStore.rememberDestination(uri);
      }
      return onAuthGate ? null : AppRoutes.authGate;

    case SessionPhase.unauthenticated:
      if (onAuthGate) {
        return pendingStore.pendingDestination != null
            ? AppRoutes.login
            : AppRoutes.welcome;
      }
      if (!onLogin && !onSuspended && !onBootstrapError) {
        pendingStore.rememberDestination(uri);
      }
      return onLogin || onWelcome ? null : AppRoutes.login;

    case SessionPhase.suspended:
      return onSuspended ? null : AppRoutes.suspended;

    case SessionPhase.bootstrapError:
      // Network/5xx error during /auth/bootstrap -> do NOT fake logout!
      return onBootstrapError ? null : '/session-error';

    case SessionPhase.active:
      if (onAuthGate ||
          onLogin ||
          onWelcome ||
          onSuspended ||
          onBootstrapError) {
        final destination = pendingStore.consumeDestination();
        return destination ?? AppRoutes.dashboard;
      }
      if (path.startsWith('/admin') &&
          !(sessionState.session?.isAdmin ?? false)) {
        return AppRoutes.workspaces;
      }
      return null;
  }
}
