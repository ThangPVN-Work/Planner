import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/connected_repository.dart';

final connectedReposProvider = FutureProvider.autoDispose
    .family<List<ConnectedRepository>, String>((ref, workspaceId) async {
      ref.watch(sessionProvider);
      final result = await ref
          .watch(githubIntegrationRepositoryProvider)
          .listConnectedRepositories(workspaceId);
      return switch (result) {
        Success(:final value) => value,
        Failed(:final failure) => throw failure,
      };
    });

final class GithubIntegrationActionState {
  const GithubIntegrationActionState({
    this.isBusy = false,
    this.availableRepos = const [],
    this.activeInstallationId,
    this.failure,
  });

  final bool isBusy;
  final List<ConnectedRepository> availableRepos;
  final String? activeInstallationId;
  final Failure? failure;
}

final class GithubIntegrationViewModel
    extends Notifier<GithubIntegrationActionState> {
  @override
  GithubIntegrationActionState build() => const GithubIntegrationActionState();

  Future<void> launchGithubAppInstall(String workspaceId) async {
    if (state.isBusy) return;
    state = const GithubIntegrationActionState(isBusy: true);
    final result = await ref
        .read(githubIntegrationRepositoryProvider)
        .createInstallationLink(workspaceId);
    switch (result) {
      case Success(:final value):
        state = const GithubIntegrationActionState();
        await ref
            .read(externalNavigationGatewayProvider)
            .openExternalUrl(value.url, sameTab: false);
      case Failed(:final failure):
        state = GithubIntegrationActionState(failure: failure);
    }
  }

  Future<void> loadAvailableForInstallation({
    required String workspaceId,
    required String installationId,
  }) async {
    final cleanId = installationId.trim();
    if (cleanId.isEmpty) return;
    state = GithubIntegrationActionState(
      isBusy: true,
      activeInstallationId: cleanId,
    );
    final result = await ref
        .read(githubIntegrationRepositoryProvider)
        .listAvailableRepositories(
          workspaceId: workspaceId,
          installationId: cleanId,
        );
    switch (result) {
      case Success(:final value):
        state = GithubIntegrationActionState(
          availableRepos: value,
          activeInstallationId: cleanId,
        );
      case Failed(:final failure):
        state = GithubIntegrationActionState(
          activeInstallationId: cleanId,
          failure: failure,
        );
    }
  }

  Future<bool> connectRepository({
    required String workspaceId,
    required String githubId,
    required String installationId,
    required int expectedWorkspaceVersion,
  }) async {
    if (state.isBusy) return false;
    state = GithubIntegrationActionState(
      isBusy: true,
      availableRepos: state.availableRepos,
      activeInstallationId: state.activeInstallationId,
    );
    final result = await ref
        .read(githubIntegrationRepositoryProvider)
        .connectRepository(
          workspaceId: workspaceId,
          githubId: githubId,
          installationId: installationId,
          expectedVersion: expectedWorkspaceVersion,
        );
    switch (result) {
      case Success():
        ref.invalidate(connectedReposProvider(workspaceId));
        ref.invalidate(activeWorkspaceProvider(workspaceId));
        ref.invalidate(accountWorkspacesProvider);
        state = const GithubIntegrationActionState();
        return true;
      case Failed(:final failure):
        state = GithubIntegrationActionState(failure: failure);
        return false;
    }
  }

  Future<bool> unlinkRepository({
    required String workspaceId,
    required String githubId,
    required int expectedWorkspaceVersion,
  }) async {
    if (state.isBusy) return false;
    state = const GithubIntegrationActionState(isBusy: true);
    final result = await ref
        .read(githubIntegrationRepositoryProvider)
        .unlinkRepository(
          workspaceId: workspaceId,
          githubId: githubId,
          expectedVersion: expectedWorkspaceVersion,
        );
    switch (result) {
      case Success():
        ref.invalidate(connectedReposProvider(workspaceId));
        ref.invalidate(activeWorkspaceProvider(workspaceId));
        ref.invalidate(accountWorkspacesProvider);
        state = const GithubIntegrationActionState();
        return true;
      case Failed(:final failure):
        state = GithubIntegrationActionState(failure: failure);
        return false;
    }
  }
}

final githubIntegrationViewModelProvider =
    NotifierProvider<GithubIntegrationViewModel, GithubIntegrationActionState>(
      GithubIntegrationViewModel.new,
    );
