import 'package:planner_frontend/core/l10n/app_strings.dart';

enum EvidenceType {
  image('image'),
  link('link'),
  pullRequest('pull_request');

  const EvidenceType(this.apiValue);
  final String apiValue;

  static EvidenceType parse(String raw) => values.firstWhere(
    (item) => item.apiValue == raw,
    orElse: () =>
        throw FormatException(AppStrings.taskReviewsUnknownEvidenceType(raw)),
  );
}

sealed class Evidence {
  const Evidence();
  EvidenceType get type;
}

final class ImageEvidence extends Evidence {
  const ImageEvidence({required this.assetId});
  final String assetId;

  @override
  EvidenceType get type => EvidenceType.image;
}

final class LinkEvidence extends Evidence {
  const LinkEvidence({required this.url});
  final String url;

  @override
  EvidenceType get type => EvidenceType.link;
}

final class PullRequestEvidence extends Evidence {
  const PullRequestEvidence({
    required this.url,
    required this.repositoryId,
    required this.prNumber,
  });

  final String url;
  final String repositoryId;
  final int prNumber;

  @override
  EvidenceType get type => EvidenceType.pullRequest;

  String get badgeLabel => 'PR #$prNumber';
}
