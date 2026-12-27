final class WorkspaceRepoSummary {
  const WorkspaceRepoSummary({
    required this.githubId,
    required this.fullName,
    required this.installationId,
  });

  final String githubId;
  final String fullName;
  final String installationId;

  String get shortName {
    final slash = fullName.indexOf('/');
    return slash >= 0 ? fullName.substring(slash + 1) : fullName;
  }
}

final class Workspace {
  Workspace({
    required this.id,
    required this.name,
    required this.taskPrefix,
    required this.version,
    required Iterable<WorkspaceRepoSummary> repositories,
    this.description = '',
    this.timezone = 'Asia/Ho_Chi_Minh',
    this.weekStartsOn = 1,
    this.labels = const [],
    this.reviewerIds = const [],
    this.joinCode,
    this.joinCodeExpiresAt,
    this.createdAt,
    this.updatedAt,
  }) : repositories = List<WorkspaceRepoSummary>.unmodifiable(repositories);

  final String id;
  final String name;
  final String description, timezone;
  final int weekStartsOn;
  final List<String> labels;
  final List<String> reviewerIds;
  final String taskPrefix;
  final int version;
  final List<WorkspaceRepoSummary> repositories;
  final String? joinCode;
  final DateTime? joinCodeExpiresAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get avatarLetter =>
      name.trim().isEmpty ? 'W' : name.trim()[0].toUpperCase();
}
