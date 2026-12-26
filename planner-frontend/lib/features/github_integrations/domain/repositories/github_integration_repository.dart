import '../../../../core/error/result.dart';
import '../entities/connected_repository.dart';

abstract interface class GithubIntegrationRepository {
  Future<Result<GithubInstallationLink>> createInstallationLink(
    String workspaceId,
  );

  Future<Result<GithubSetupCompletion>> completeSetup({
    required String state,
    required String installationId,
  });

  Future<Result<List<ConnectedRepository>>> listConnectedRepositories(
    String workspaceId,
  );

  Future<Result<List<ConnectedRepository>>> listAvailableRepositories({
    required String workspaceId,
    required String installationId,
  });

  Future<Result<List<ConnectedRepository>>> connectRepository({
    required String workspaceId,
    required String githubId,
    required String installationId,
    required int expectedVersion,
  });

  Future<Result<List<ConnectedRepository>>> unlinkRepository({
    required String workspaceId,
    required String githubId,
    required int expectedVersion,
  });
}
