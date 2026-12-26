import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../shared/domain/models/disnote_document.dart';
import '../../domain/entities/evidence.dart';
import '../../domain/entities/submission_snapshot.dart';

abstract final class EvidenceDto {
  static Evidence fromJson(Map<String, Object?> json) {
    final type = EvidenceType.parse(json['type']?.toString() ?? '');
    switch (type) {
      case EvidenceType.image:
        final assetId = json['assetId']?.toString();
        if (assetId == null || assetId.isEmpty) {
          throw const FormatException(
            AppStrings.taskReviewsMissingAssetidInImageEvidence,
          );
        }
        return ImageEvidence(assetId: assetId);
      case EvidenceType.link:
        final url = json['url']?.toString();
        if (url == null || url.isEmpty) {
          throw const FormatException(
            AppStrings.taskReviewsMissingUrlInLinkEvidence,
          );
        }
        return LinkEvidence(url: url);
      case EvidenceType.pullRequest:
        final url = json['url']?.toString();
        final github = json['github'];
        if (url == null || github is! Map) {
          throw const FormatException(
            AppStrings.taskReviewsInvalidPullRequestEvidence,
          );
        }
        final ghMap = Map<String, Object?>.from(github);
        final repoId = ghMap['repositoryId']?.toString();
        final prNum = ghMap['number'];
        if (repoId == null || prNum is! num) {
          throw const FormatException(
            AppStrings.taskReviewsInvalidPullRequestGithubMetadata,
          );
        }
        return PullRequestEvidence(
          url: url,
          repositoryId: repoId,
          prNumber: prNum.toInt(),
        );
    }
  }

  static Map<String, Object?> toJson(Evidence item) => switch (item) {
    ImageEvidence(:final assetId) => <String, Object?>{
      'type': EvidenceType.image.apiValue,
      'assetId': assetId,
    },
    LinkEvidence(:final url) => <String, Object?>{
      'type': EvidenceType.link.apiValue,
      'url': url,
    },
    PullRequestEvidence(:final url, :final repositoryId, :final prNumber) =>
      <String, Object?>{
        'type': EvidenceType.pullRequest.apiValue,
        'url': url,
        'github': <String, Object?>{
          'repositoryId': repositoryId,
          'number': prNumber,
        },
      },
  };

  static SubmissionSnapshot parseSnapshot(Map<String, Object?> json) {
    final title = json['title']?.toString() ?? '';
    final rawDesc = json['description'];
    if (rawDesc is! Map) {
      throw const FormatException(
        AppStrings.taskReviewsInvalidSnapshotDescription,
      );
    }
    List<String> strings(Object? raw) => raw is List
        ? raw.map((e) => e.toString()).toList(growable: false)
        : const [];

    return SubmissionSnapshot(
      title: title,
      description: DisNoteDocumentValue.fromJson(
        Map<String, Object?>.from(rawDesc),
      ),
      assigneeIds: strings(json['assignee']),
      mentionIds: strings(json['mentions']),
    );
  }

  static TaskReview parseReview(Map<String, Object?> json) {
    final id = json['id'];
    final taskId = json['taskId'];
    final updateId = json['updateId'];
    final creator = json['creator'];
    final verdict = json['verdict'];
    final comment = json['comment'];
    final createdAt = json['createdAt'];
    if (id is! String ||
        taskId is! String ||
        updateId is! String ||
        creator is! String ||
        verdict is! String ||
        comment is! String ||
        createdAt is! String) {
      throw const FormatException(
        AppStrings.taskReviewsInvalidTaskreviewPayload,
      );
    }
    return TaskReview(
      id: id,
      taskId: taskId,
      updateId: updateId,
      creatorId: creator,
      verdict: ReviewVerdict.parse(verdict),
      comment: comment,
      createdAt: DateTime.parse(createdAt).toUtc(),
    );
  }
}
