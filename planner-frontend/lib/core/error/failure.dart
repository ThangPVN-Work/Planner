import 'package:planner_frontend/core/error/failure_codes.dart';

final class Failure {
  const Failure(
    this.code,
    this.message, {
    this.statusCode,
    this.correlationId,
    this.retryAfter,
    this.fieldErrors = const {},
  });

  final String code;
  final String message;
  final int? statusCode;
  final String? correlationId;
  final Duration? retryAfter;
  final Map<String, String> fieldErrors;

  bool get isUnauthorized =>
      statusCode == 401 ||
      code == FailureCodes.authRequired ||
      code == FailureCodes.invalidIdToken;

  bool get isSuspended => code == FailureCodes.userSuspended;

  bool get isForbidden =>
      statusCode == 403 ||
      code == FailureCodes.forbidden ||
      code == FailureCodes.googleSignInRequired ||
      code == FailureCodes.installationNotAuthorized;

  bool get isRecentAuthRequired => code == FailureCodes.recentAuthRequired;

  bool get isNotFound =>
      statusCode == 404 || code == FailureCodes.resourceNotFound;

  bool get isConflict =>
      statusCode == 409 ||
      code == FailureCodes.taskVersionConflict ||
      code == FailureCodes.workspaceVersionConflict ||
      code == FailureCodes.staleSubmission ||
      code == FailureCodes.invalidTaskTransition;

  bool get isStaleSubmission => code == FailureCodes.staleSubmission;

  bool get isOwnerTransferRequired =>
      code == FailureCodes.ownerTransferRequired;

  bool get isRateLimited =>
      statusCode == 429 || code == FailureCodes.rateLimited;

  bool get isNetworkOrTimeout =>
      code == FailureCodes.networkError ||
      code == FailureCodes.requestTimeout ||
      statusCode == 503;

  @override
  String toString() => 'Failure($code, status=$statusCode): $message';
}
