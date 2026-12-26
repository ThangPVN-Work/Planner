import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../domain/entities/invitation.dart';

final class InvitationDto {
  static Invitation fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final workspaceId = json['workspaceId'];
    final email = json['email'];
    final creator = json['creator'];
    final status = json['status'];
    final expiresAt = json['expiresAt'];
    final createdAt = json['createdAt'];

    if (id is! String ||
        workspaceId is! String ||
        email is! String ||
        creator is! String ||
        status is! String ||
        expiresAt is! String ||
        createdAt is! String) {
      throw const FormatException(
        AppStrings.workspacesInvalidInvitationPayload,
      );
    }

    return Invitation(
      id: id,
      workspaceId: workspaceId,
      email: email,
      creatorId: creator,
      status: InvitationStatus.parse(status),
      expiresAt: DateTime.parse(expiresAt).toUtc(),
      createdAt: DateTime.parse(createdAt).toUtc(),
    );
  }

  static CreatedInvitation fromCreateResponse(Map<String, Object?> json) {
    final invRaw = json['invitation'];
    final token = json['token'];
    if (invRaw is! Map || token is! String || token.isEmpty) {
      throw const FormatException(
        AppStrings.workspacesInvalidCreateinvitationResponse,
      );
    }
    return CreatedInvitation(
      invitation: fromJson(Map<String, Object?>.from(invRaw)),
      oneTimeToken: token,
    );
  }
}
