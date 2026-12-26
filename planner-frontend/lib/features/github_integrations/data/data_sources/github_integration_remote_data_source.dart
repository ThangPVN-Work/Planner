import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/connected_repository.dart';

final class GithubIntegrationRemoteDataSource {
  const GithubIntegrationRemoteDataSource(this._api);

  final ApiClient _api;

  ConnectedRepository _parseRepo(Map<String, Object?> json) {
    final githubId = json['githubId']?.toString();
    final fullName = json['fullName']?.toString();
    final installationId = json['installationId']?.toString();
    if (githubId == null || fullName == null || installationId == null) {
      throw const FormatException(
        AppStrings.githubIntegrationsInvalidConnectedrepositoryPayload,
      );
    }
    return ConnectedRepository(
      githubId: githubId,
      fullName: fullName,
      installationId: installationId,
    );
  }

  List<ConnectedRepository> _parseRepoList(Object? raw) {
    if (raw is! List) {
      throw const FormatException(
        AppStrings.githubIntegrationsExpectedListOfConnectedrepository,
      );
    }
    return raw
        .whereType<Map>()
        .map((item) => _parseRepo(Map<String, Object?>.from(item)))
        .toList(growable: false);
  }

  Future<GithubInstallationLink> createInstallationLink(
    String workspaceId,
  ) async {
    final raw = await _api.post<Object?>(
      ApiPaths.githubInstallationLink(workspaceId),
    );
    if (raw is! Map) {
      throw const FormatException(
        AppStrings.githubIntegrationsInvalidInstallationLinkResponse,
      );
    }
    final map = Map<String, Object?>.from(raw);
    final url = map['url'];
    final state = map['state'];
    final expiresAt = map['expiresAt'];
    if (url is! String || state is! String || expiresAt is! String) {
      throw const FormatException(
        AppStrings.githubIntegrationsMissingFieldsInInstallationLink,
      );
    }
    final uri = Uri.parse(url);
    return GithubInstallationLink(
      url: uri,
      state: state,
      expiresAt: DateTime.parse(expiresAt).toUtc(),
    );
  }

  Future<GithubSetupCompletion> completeSetup({
    required String state,
    required String installationId,
  }) async {
    final raw = await _api.get<Object?>(
      ApiPaths.githubSetup,
      queryParameters: <String, Object?>{
        'state': state,
        'installationId': installationId,
      },
    );
    if (raw is! Map) {
      throw const FormatException(
        AppStrings.githubIntegrationsInvalidGithubSetupResponse,
      );
    }
    final map = Map<String, Object?>.from(raw);
    final workspaceId = map['workspaceId'];
    if (workspaceId is! String) {
      throw const FormatException(
        AppStrings.githubIntegrationsMissingWorkspaceidInSetupResponse,
      );
    }
    return GithubSetupCompletion(
      workspaceId: workspaceId,
      repositories: _parseRepoList(map['repositories']),
    );
  }

  Future<List<ConnectedRepository>> listConnected(String workspaceId) async {
    final raw = await _api.get<Object?>(
      ApiPaths.githubRepositories(workspaceId),
    );
    return _parseRepoList(raw);
  }

  Future<List<ConnectedRepository>> listAvailable({
    required String workspaceId,
    required String installationId,
  }) async {
    final raw = await _api.get<Object?>(
      ApiPaths.availableGithubRepositories(workspaceId),
      queryParameters: <String, Object?>{'installationId': installationId},
    );
    return _parseRepoList(raw);
  }

  Future<List<ConnectedRepository>> connect({
    required String workspaceId,
    required String githubId,
    required String installationId,
    required int expectedVersion,
  }) async {
    final raw = await _api.post<Object?>(
      ApiPaths.githubRepositories(workspaceId),
      data: <String, Object?>{
        'githubId': githubId,
        'installationId': installationId,
        'expectedVersion': expectedVersion,
      },
    );
    return _parseRepoList(raw);
  }

  Future<List<ConnectedRepository>> unlink({
    required String workspaceId,
    required String githubId,
    required int expectedVersion,
  }) async {
    final raw = await _api.delete<Object?>(
      ApiPaths.githubRepository(workspaceId, githubId),
      queryParameters: <String, Object?>{'expectedVersion': expectedVersion},
    );
    return _parseRepoList(raw);
  }
}
