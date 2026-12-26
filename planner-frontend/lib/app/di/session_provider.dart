import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/failure.dart';
import '../../core/error/result.dart';
import '../../features/auth/domain/entities/auth_identity.dart';
import '../../features/auth/domain/entities/planner_session.dart';
import '../../features/workspaces/domain/entities/workspace.dart';
import 'core_providers.dart';
import 'repository_providers.dart';

enum SessionPhase {
  initializing,
  unauthenticated,
  bootstrapping,
  active,
  suspended,
  bootstrapError,
}

final class SessionState {
  const SessionState({
    required this.phase,
    this.identity,
    this.session,
    this.failure,
  });

  const SessionState.initializing() : this(phase: SessionPhase.initializing);

  final SessionPhase phase;
  final AuthIdentity? identity;
  final PlannerSession? session;
  final Failure? failure;

  bool get isAuthenticated => phase == SessionPhase.active && session != null;

  bool get isLoading =>
      phase == SessionPhase.initializing || phase == SessionPhase.bootstrapping;
}

final authIdentityStreamProvider = StreamProvider<AuthIdentity?>(
  (ref) => ref.watch(authRepositoryProvider).watchIdentity(),
);

final class SessionNotifier extends Notifier<SessionState> {
  int _generation = 0;

  @override
  SessionState build() {
    final identityAsync = ref.watch(authIdentityStreamProvider);
    return identityAsync.when(
      loading: () => const SessionState.initializing(),
      error: (err, _) => SessionState(
        phase: SessionPhase.unauthenticated,
        failure: Failure(FailureCodes.authStreamError, err.toString()),
      ),
      data: (identity) {
        if (identity == null) {
          return const SessionState(phase: SessionPhase.unauthenticated);
        }
        Future.microtask(() => _bootstrapForIdentity(identity));
        return SessionState(
          phase: SessionPhase.bootstrapping,
          identity: identity,
        );
      },
    );
  }

  Future<void> _bootstrapForIdentity(AuthIdentity identity) async {
    final currentGen = ++_generation;
    final result = await ref.read(bootstrapSessionUseCaseProvider).execute();
    if (currentGen != _generation) return;

    switch (result) {
      case Success(:final value):
        if (value.isSuspended) {
          state = SessionState(
            phase: SessionPhase.suspended,
            identity: identity,
            session: value,
            failure: const Failure(
              FailureCodes.userSuspended,
              AppStrings.appTaiKhoanCuaBanHienDangBi,
              statusCode: 403,
            ),
          );
          return;
        }
        state = SessionState(
          phase: SessionPhase.active,
          identity: identity,
          session: value,
        );
      case Failed(:final failure):
        if (failure.isSuspended) {
          state = SessionState(
            phase: SessionPhase.suspended,
            identity: identity,
            failure: failure,
          );
        } else if (failure.isUnauthorized) {
          await ref.read(authRepositoryProvider).signOut();
          state = SessionState(
            phase: SessionPhase.unauthenticated,
            failure: failure,
          );
        } else {
          // Network or 5xx error during bootstrap: do NOT fake logout!
          state = SessionState(
            phase: SessionPhase.bootstrapError,
            identity: identity,
            failure: failure,
          );
        }
    }
  }

  Future<void> retryBootstrap() async {
    final identity =
        state.identity ?? ref.read(authRepositoryProvider).currentIdentity;
    if (identity == null) {
      state = const SessionState(phase: SessionPhase.unauthenticated);
      return;
    }
    state = SessionState(phase: SessionPhase.bootstrapping, identity: identity);
    await _bootstrapForIdentity(identity);
  }

  Future<void> refreshSessionProfile() async {
    if (!state.isAuthenticated) return;
    final result = await ref.read(authRepositoryProvider).fetchCurrentSession();
    if (result case Success(:final value)) {
      state = SessionState(
        phase: value.isSuspended ? SessionPhase.suspended : SessionPhase.active,
        identity: state.identity,
        session: value,
      );
    }
  }

  void updateDisplayNameLocally(String displayName) {
    final current = state.session;
    if (current == null) return;
    state = SessionState(
      phase: state.phase,
      identity: state.identity,
      session: current.copyWith(displayName: displayName),
    );
  }

  Future<void> signOutAndClearScope() async {
    ++_generation;
    ref.read(pendingDestinationStoreProvider).clearAll();
    if (ref.read(demoModeProvider)) {
      await ref.read(authRepositoryProvider).signOut();
      ref.read(demoModeProvider.notifier).disableDemoPreview();
    } else {
      await ref.read(authRepositoryProvider).signOut();
    }
    ref.invalidate(accountWorkspacesProvider);
    state = const SessionState(phase: SessionPhase.unauthenticated);
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);

/// Account-scoped workspace list query. Keyed automatically by active session ID.
final accountWorkspacesProvider = FutureProvider.autoDispose<List<Workspace>>((
  ref,
) async {
  final sessionState = ref.watch(sessionProvider);
  final session = sessionState.session;
  if (session == null || sessionState.phase != SessionPhase.active) {
    return const <Workspace>[];
  }
  final result = await ref.watch(workspaceRepositoryProvider).listWorkspaces();
  return switch (result) {
    Success(:final value) => value.items,
    Failed(:final failure) => throw failure,
  };
});

/// Scoped single workspace provider (accountId + workspaceId).
final activeWorkspaceProvider = FutureProvider.autoDispose
    .family<Workspace, String>((ref, workspaceId) async {
      final session = ref.watch(sessionProvider).session;
      if (session == null) {
        throw const Failure(
          FailureCodes.authRequired,
          AppStrings.appChuaDangNhap,
        );
      }
      final result = await ref
          .watch(workspaceRepositoryProvider)
          .getWorkspace(workspaceId);
      return switch (result) {
        Success(:final value) => value,
        Failed(:final failure) => throw failure,
      };
    });
