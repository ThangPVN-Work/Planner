import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_codes.dart';
import '../../../../core/error/result.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../auth/domain/entities/planner_session.dart';
import '../states/user_admin_state.dart';

final class UserAdminViewModel extends Notifier<UserAdminState> {
  @override
  UserAdminState build() {
    ref.watch(sessionProvider);
    return const UserAdminState();
  }

  Future<void> updateStatus({
    required String userId,
    required AccountStatus status,
  }) async {
    if (state.isSubmitting) return;
    final trimmed = userId.trim();
    if (!RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(trimmed)) {
      state = const UserAdminState(
        failure: Failure(
          FailureCodes.validationFailed,
          AppStrings.adminMongoUserIdPhaiGomDung24,
        ),
      );
      return;
    }

    final actor = ref.read(sessionProvider).session?.id;
    state = const UserAdminState(isSubmitting: true);
    final result = await ref
        .read(adminRepositoryProvider)
        .updateUserStatus(userId: trimmed, status: status);
    if (!ref.mounted || actor != ref.read(sessionProvider).session?.id) {
      return;
    }
    switch (result) {
      case Success(:final value):
        state = UserAdminState(lastUpdatedUser: value);
      case Failed(:final failure):
        state = UserAdminState(failure: failure);
    }
  }
}

final userAdminViewModelProvider =
    NotifierProvider<UserAdminViewModel, UserAdminState>(
      UserAdminViewModel.new,
    );
