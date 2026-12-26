final class ConnectedRepository {
  const ConnectedRepository({
    required this.githubId,
    required this.fullName,
    required this.installationId,
  });

  final String githubId;
  final String fullName;
  final String installationId;

  String get ownerName {
    final idx = fullName.indexOf('/');
    return idx > 0 ? fullName.substring(0, idx) : '';
  }

  String get repoName {
    final idx = fullName.indexOf('/');
    return idx >= 0 ? fullName.substring(idx + 1) : fullName;
  }
}

final class GithubInstallationLink {
  const GithubInstallationLink({
    required this.url,
    required this.state,
    required this.expiresAt,
  });

  final Uri url;
  final String state;
  final DateTime expiresAt;
}

final class GithubSetupCompletion {
  GithubSetupCompletion({
    required this.workspaceId,
    required Iterable<ConnectedRepository> repositories,
  }) : repositories = List<ConnectedRepository>.unmodifiable(repositories);

  final String workspaceId;
  final List<ConnectedRepository> repositories;
}
