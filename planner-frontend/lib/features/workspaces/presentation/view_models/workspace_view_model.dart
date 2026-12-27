import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../domain/entities/invitation.dart';
import '../../domain/entities/workspace.dart';
import '../../domain/entities/workspace_member.dart';

final workspaceMembersProvider = FutureProvider.autoDispose
    .family<List<WorkspaceMember>, String>((ref, workspaceId) async {
      ref.watch(sessionProvider);
      final repo = ref.watch(workspaceRepositoryProvider);
      final result = await collectPages<WorkspaceMember>(
        (cursor) => repo.listMembers(workspaceId: workspaceId, cursor: cursor),
        active: () => ref.mounted,
      );
      return switch (result) {
        Success(:final value) => value.items,
        Failed(:final failure) => throw failure,
      };
    });

final workspaceInvitationsProvider = FutureProvider.autoDispose
    .family<List<Invitation>, String>((ref, workspaceId) async {
      final session = ref.watch(sessionProvider).session;
      if (session == null || !session.ownsWorkspace(workspaceId)) {
        return const <Invitation>[];
      }
      final result = await ref
          .watch(workspaceRepositoryProvider)
          .listInvitations(workspaceId: workspaceId);
      return switch (result) {
        Success(:final value) => value.items,
        Failed(:final failure) => throw failure,
      };
    });

final workspaceJoinCodeProvider = FutureProvider.autoDispose
    .family<JoinCodeInfo?, String>((ref, workspaceId) async {
      final session = ref.watch(sessionProvider).session;
      if (session == null || !session.ownsWorkspace(workspaceId)) {
        return null;
      }
      final result = await ref
          .watch(workspaceRepositoryProvider)
          .getJoinCode(workspaceId);
      return switch (result) {
        Success(:final value) => value,
        Failed(:final failure) => throw failure,
      };
    });

final class WorkspaceActionState {
  const WorkspaceActionState({this.isBusy = false, this.failure});

  final bool isBusy;
  final Failure? failure;
}

final class WorkspaceViewModel extends Notifier<WorkspaceActionState> {
  @override
  WorkspaceActionState build() => const WorkspaceActionState();

  void clearError() => state = const WorkspaceActionState();

  void _invalidateWorkspaceScope(String workspaceId) {
    ref.invalidate(accountWorkspacesProvider);
    ref.invalidate(activeWorkspaceProvider(workspaceId));
    ref.invalidate(workspaceMembersProvider(workspaceId));
    ref.invalidate(workspaceInvitationsProvider(workspaceId));
    ref.invalidate(workspaceJoinCodeProvider(workspaceId));
  }

  Future<Workspace?> createWorkspace({
    required String name,
    required String taskPrefix,
  }) async {
    if (state.isBusy) return null;
    final cleanName = name.trim();
    final cleanPrefix = taskPrefix.trim().toUpperCase();
    if (cleanName.isEmpty || cleanName.length > 100) {
      state = const WorkspaceActionState(
        failure: Failure(
          FailureCodes.validationFailed,
          AppStrings.workspacesTenWorkspacePhaiTu1100Ky,
        ),
      );
      return null;
    }
    if (!RegExp(r'^[A-Z][A-Z0-9]{1,9}$').hasMatch(cleanPrefix)) {
      state = const WorkspaceActionState(
        failure: Failure(
          FailureCodes.validationFailed,
          AppStrings.workspacesMaTienToTaskTaskprefixPhaiBat,
        ),
      );
      return null;
    }

    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .createWorkspace(name: cleanName, taskPrefix: cleanPrefix);
    switch (result) {
      case Success(:final value):
        await ref.read(sessionProvider.notifier).refreshSessionProfile();
        ref.invalidate(accountWorkspacesProvider);
        state = const WorkspaceActionState();
        return value;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return null;
    }
  }

  Future<Workspace?> renameWorkspace({
    required Workspace workspace,
    required String name,
  }) async {
    if (state.isBusy) return null;
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .updateWorkspace(
          workspaceId: workspace.id,
          name: name,
          expectedVersion: workspace.version,
        );
    switch (result) {
      case Success(:final value):
        _invalidateWorkspaceScope(workspace.id);
        state = const WorkspaceActionState();
        return value;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return null;
    }
  }

  Future<Workspace?> joinByCode(String rawCode) async {
    if (state.isBusy) return null;
    final clean = rawCode.trim().toUpperCase();
    if (!RegExp(r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{10}$').hasMatch(clean)) {
      state = const WorkspaceActionState(
        failure: Failure(
          FailureCodes.validationFailed,
          AppStrings.workspacesMaJoinCodeGomDung10Ky,
        ),
      );
      return null;
    }
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .joinByCode(clean);
    switch (result) {
      case Success(:final value):
        await ref.read(sessionProvider.notifier).refreshSessionProfile();
        _invalidateWorkspaceScope(value.id);
        state = const WorkspaceActionState();
        return value;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return null;
    }
  }

  Future<Workspace?> acceptInvitation(String token) async {
    if (state.isBusy) return null;
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(acceptInvitationUseCaseProvider)
        .execute(token);
    switch (result) {
      case Success(:final value):
        await ref.read(sessionProvider.notifier).refreshSessionProfile();
        _invalidateWorkspaceScope(value.id);
        state = const WorkspaceActionState();
        return value;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return null;
    }
  }

  Future<CreatedInvitation?> inviteMember({
    required String workspaceId,
    required String email,
  }) async {
    if (state.isBusy) return null;
    final cleanEmail = email.trim();
    if (!cleanEmail.contains('@') || cleanEmail.length < 5) {
      state = const WorkspaceActionState(
        failure: Failure(
          FailureCodes.validationFailed,
          AppStrings.workspacesVuiLongNhapEmailHopLe,
        ),
      );
      return null;
    }
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .createInvitation(workspaceId: workspaceId, email: cleanEmail);
    switch (result) {
      case Success(:final value):
        ref.invalidate(workspaceInvitationsProvider(workspaceId));
        state = const WorkspaceActionState();
        return value;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return null;
    }
  }

  Future<bool> revokeInvitation({
    required String workspaceId,
    required String invitationId,
  }) async {
    if (state.isBusy) return false;
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .revokeInvitation(workspaceId: workspaceId, invitationId: invitationId);
    switch (result) {
      case Success():
        ref.invalidate(workspaceInvitationsProvider(workspaceId));
        state = const WorkspaceActionState();
        return true;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return false;
    }
  }

  Future<bool> rotateJoinCode(Workspace workspace) async {
    if (state.isBusy) return false;
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .rotateJoinCode(
          workspaceId: workspace.id,
          expectedVersion: workspace.version,
        );
    switch (result) {
      case Success():
        _invalidateWorkspaceScope(workspace.id);
        state = const WorkspaceActionState();
        return true;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return false;
    }
  }

  Future<bool> clearJoinCode(Workspace workspace) async {
    if (state.isBusy) return false;
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .clearJoinCode(
          workspaceId: workspace.id,
          expectedVersion: workspace.version,
        );
    switch (result) {
      case Success():
        _invalidateWorkspaceScope(workspace.id);
        state = const WorkspaceActionState();
        return true;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return false;
    }
  }

  Future<bool> removeMember({
    required String workspaceId,
    required String userId,
  }) async {
    if (state.isBusy) return false;
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .removeMember(workspaceId: workspaceId, userId: userId);
    switch (result) {
      case Success():
        ref.invalidate(workspaceMembersProvider(workspaceId));
        state = const WorkspaceActionState();
        return true;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return false;
    }
  }

  Future<bool> transferOwnership({
    required Workspace workspace,
    required String newOwnerId,
  }) async {
    if (state.isBusy) return false;
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .transferOwnership(
          workspaceId: workspace.id,
          newOwnerId: newOwnerId,
          expectedVersion: workspace.version,
        );
    switch (result) {
      case Success():
        await ref.read(sessionProvider.notifier).refreshSessionProfile();
        _invalidateWorkspaceScope(workspace.id);
        state = const WorkspaceActionState();
        return true;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return false;
    }
  }

  Future<Result<Workspace>> updateReviewers({
    required Workspace workspace,
    required List<String> reviewerIds,
  }) async {
    final result = await ref
        .read(workspaceRepositoryProvider)
        .updateWorkspace(
          workspaceId: workspace.id,
          name: workspace.name,
          expectedVersion: workspace.version,
          reviewerIds: reviewerIds,
        );
    if (result.isSuccess) {
      ref.invalidate(activeWorkspaceProvider(workspace.id));
    }
    return result;
  }

  Future<bool> leaveWorkspace(String workspaceId) async {
    if (state.isBusy) return false;
    state = const WorkspaceActionState(isBusy: true);
    final result = await ref
        .read(workspaceRepositoryProvider)
        .leaveWorkspace(workspaceId);
    switch (result) {
      case Success():
        await ref.read(sessionProvider.notifier).refreshSessionProfile();
        ref.invalidate(accountWorkspacesProvider);
        state = const WorkspaceActionState();
        return true;
      case Failed(:final failure):
        state = WorkspaceActionState(failure: failure);
        return false;
    }
  }
}

final workspaceViewModelProvider =
    NotifierProvider<WorkspaceViewModel, WorkspaceActionState>(
      WorkspaceViewModel.new,
    );
