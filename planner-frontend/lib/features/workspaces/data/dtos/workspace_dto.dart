import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../domain/entities/invitation.dart';
import '../../domain/entities/workspace.dart';
import '../../domain/entities/workspace_member.dart';

final class WorkspaceDto {
  const WorkspaceDto({
    required this.id,
    required this.name,
    required this.taskPrefix,
    required this.version,
    required this.repositories,
    this.description = '',
    this.timezone = 'Asia/Ho_Chi_Minh',
    this.weekStartsOn = 1,
    this.labels = const [],
    this.reviewerIds = const [],
    this.joinCode,
    this.joinCodeExpiresAt,
    this.createdAt,
    this.updatedAt,
  });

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

  factory WorkspaceDto.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final name = json['name'];
    final taskPrefix = json['taskPrefix'];
    final version = json['version'];
    if (id is! String ||
        name is! String ||
        taskPrefix is! String ||
        version is! num) {
      throw const FormatException(AppStrings.workspacesInvalidWorkspacePayload);
    }
    final rawRepos = json['repositories'];
    final repos = rawRepos is List
        ? rawRepos
              .whereType<Map>()
              .map((item) {
                final map = Map<String, Object?>.from(item);
                return WorkspaceRepoSummary(
                  githubId: map['githubId']?.toString() ?? '',
                  fullName: map['fullName']?.toString() ?? '',
                  installationId: map['installationId']?.toString() ?? '',
                );
              })
              .toList(growable: false)
        : const <WorkspaceRepoSummary>[];

    return WorkspaceDto(
      id: id,
      name: name,
      description: json['description'] as String? ?? '',
      timezone: json['timezone'] as String? ?? 'Asia/Ho_Chi_Minh',
      weekStartsOn: (json['weekStartsOn'] as num?)?.toInt() ?? 1,
      labels: (json['labels'] as List?)?.cast<String>() ?? [],
      reviewerIds: (json['reviewerIds'] as List?)?.cast<String>() ?? [],
      taskPrefix: taskPrefix,
      version: version.toInt(),
      repositories: repos,
      joinCode: json['joinCode'] as String?,
      joinCodeExpiresAt: _parseOptionalDate(json['joinCodeExpiresAt']),
      createdAt: _parseOptionalDate(json['createdAt']),
      updatedAt: _parseOptionalDate(json['updatedAt']),
    );
  }

  Workspace toEntity() => Workspace(
    id: id,
    name: name,
    description: description,
    timezone: timezone,
    weekStartsOn: weekStartsOn,
    labels: labels,
    reviewerIds: reviewerIds,
    taskPrefix: taskPrefix,
    version: version,
    repositories: repositories,
    joinCode: joinCode,
    joinCodeExpiresAt: joinCodeExpiresAt,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  static DateTime? _parseOptionalDate(Object? raw) {
    if (raw is String && raw.isNotEmpty) {
      return DateTime.parse(raw).toUtc();
    }
    return null;
  }
}

final class WorkspaceMemberDto {
  static WorkspaceMember fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final displayName = json['displayName'];
    final email = json['email'];
    if (id is! String || displayName is! String || email is! String) {
      throw const FormatException(
        AppStrings.workspacesInvalidWorkspaceMemberPayload,
      );
    }
    return WorkspaceMember(
      id: id,
      displayName: displayName,
      email: email,
      role: json["workspaceRole"] as String? ?? "member",
      joinedAt: json["joinedAt"] is String
          ? DateTime.tryParse(json["joinedAt"] as String)
          : null,
    );
  }
}

final class JoinCodeInfoDto {
  static JoinCodeInfo fromJson(Map<String, Object?> json) {
    final version = json['version'];
    if (version is! num) {
      throw const FormatException(AppStrings.workspacesInvalidJoinCodeResponse);
    }
    final expiresRaw = json['joinCodeExpiresAt'];
    return JoinCodeInfo(
      version: version.toInt(),
      joinCode: json['joinCode'] as String?,
      joinCodeExpiresAt: expiresRaw is String && expiresRaw.isNotEmpty
          ? DateTime.parse(expiresRaw).toUtc()
          : null,
    );
  }
}
