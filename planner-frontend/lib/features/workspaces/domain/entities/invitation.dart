import 'package:planner_frontend/core/l10n/app_strings.dart';

enum InvitationStatus {
  pending('pending', AppStrings.workspacesChoXacNhan),
  accepted('accepted', AppStrings.workspacesDaChapNhan),
  revoked('revoked', AppStrings.workspacesDaThuHoi),
  expired('expired', AppStrings.workspacesDaHetHan);

  const InvitationStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static InvitationStatus parse(String raw) => values.firstWhere(
    (item) => item.apiValue == raw,
    orElse: () => throw FormatException(
      AppStrings.workspacesUnknownInvitationStatus(raw),
    ),
  );
}

final class Invitation {
  const Invitation({
    required this.id,
    required this.workspaceId,
    required this.email,
    required this.creatorId,
    required this.status,
    required this.expiresAt,
    required this.createdAt,
  });

  final String id;
  final String workspaceId;
  final String email;
  final String creatorId;
  final InvitationStatus status;
  final DateTime expiresAt;
  final DateTime createdAt;

  bool get isPending => status == InvitationStatus.pending;
}

final class CreatedInvitation {
  const CreatedInvitation({
    required this.invitation,
    required this.oneTimeToken,
  });

  final Invitation invitation;
  final String oneTimeToken;
}

final class JoinCodeInfo {
  const JoinCodeInfo({
    required this.version,
    this.joinCode,
    this.joinCodeExpiresAt,
  });

  final int version;
  final String? joinCode;
  final DateTime? joinCodeExpiresAt;

  bool get isActive => joinCode != null && joinCode!.isNotEmpty;
}
