import '../../../../core/error/result.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../domain/entities/connected_repository.dart';
import '../../domain/repositories/github_integration_repository.dart';
import '../data_sources/github_integration_remote_data_source.dart';

final class GithubIntegrationRepositoryImpl
    implements GithubIntegrationRepository {
  const GithubIntegrationRepositoryImpl(this._remote);

  final GithubIntegrationRemoteDataSource _remote;

  Future<Result<T>> _guard<T>(Future<T> Function() fn) async {
    try {
      return Success(await fn());
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<GithubInstallationLink>> createInstallationLink(
    String workspaceId,
  ) => _guard(() => _remote.createInstallationLink(workspaceId));

  @override
  Future<Result<GithubSetupCompletion>> completeSetup({
    required String state,
    required String installationId,
  }) => _guard(
    () => _remote.completeSetup(state: state, installationId: installationId),
  );

  @override
  Future<Result<List<ConnectedRepository>>> listConnectedRepositories(
    String workspaceId,
  ) => _guard(() => _remote.listConnected(workspaceId));

  @override
  Future<Result<List<ConnectedRepository>>> listAvailableRepositories({
    required String workspaceId,
    required String installationId,
  }) => _guard(
    () => _remote.listAvailable(
      workspaceId: workspaceId,
      installationId: installationId,
    ),
  );

  @override
  Future<Result<List<ConnectedRepository>>> connectRepository({
    required String workspaceId,
    required String githubId,
    required String installationId,
    required int expectedVersion,
  }) => _guard(
    () => _remote.connect(
      workspaceId: workspaceId,
      githubId: githubId,
      installationId: installationId,
      expectedVersion: expectedVersion,
    ),
  );

  @override
  Future<Result<List<ConnectedRepository>>> unlinkRepository({
    required String workspaceId,
    required String githubId,
    required int expectedVersion,
  }) => _guard(
    () => _remote.unlink(
      workspaceId: workspaceId,
      githubId: githubId,
      expectedVersion: expectedVersion,
    ),
  );
}
