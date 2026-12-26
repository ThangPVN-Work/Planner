import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';

final class ProfileFormState {
  const ProfileFormState({
    this.isSaving = false,
    this.isRevokingSessions = false,
    this.savedBannerVisible = true,
    this.failure,
    this.successMessage,
  });

  final bool isSaving;
  final bool isRevokingSessions;
  final bool savedBannerVisible;
  final Failure? failure;
  final String? successMessage;

  ProfileFormState copyWith({
    bool? isSaving,
    bool? isRevokingSessions,
    bool? savedBannerVisible,
    Failure? failure,
    bool clearFailure = false,
    String? successMessage,
    bool clearSuccess = false,
  }) => ProfileFormState(
    isSaving: isSaving ?? this.isSaving,
    isRevokingSessions: isRevokingSessions ?? this.isRevokingSessions,
    savedBannerVisible: savedBannerVisible ?? this.savedBannerVisible,
    failure: clearFailure ? null : (failure ?? this.failure),
    successMessage: clearSuccess
        ? null
        : (successMessage ?? this.successMessage),
  );
}

final class ProfileViewModel extends Notifier<ProfileFormState> {
  @override
  ProfileFormState build() => const ProfileFormState();

  void markDirty() {
    if (state.savedBannerVisible || state.failure != null) {
      state = state.copyWith(
        savedBannerVisible: false,
        clearFailure: true,
        clearSuccess: true,
      );
    }
  }

  Future<bool> saveDisplayName(String rawName) async {
    if (state.isSaving) return false;
    final trimmed = rawName.trim();
    if (trimmed.isEmpty || trimmed.length > 100) {
      state = state.copyWith(
        failure: const Failure(
          FailureCodes.validationFailed,
          AppStrings.profileTenHienThiPhaiTu1Den,
        ),
      );
      return false;
    }

    state = state.copyWith(
      isSaving: true,
      clearFailure: true,
      clearSuccess: true,
    );

    final result = await ref
        .read(profileRepositoryProvider)
        .updateDisplayName(trimmed);
    switch (result) {
      case Success(:final value):
        ref
            .read(sessionProvider.notifier)
            .updateDisplayNameLocally(value.displayName);
        await ref.read(sessionProvider.notifier).refreshSessionProfile();
        state = state.copyWith(
          isSaving: false,
          savedBannerVisible: true,
          successMessage: AppStrings.profileDaLuuTenHienThiMoi,
        );
        return true;
      case Failed(:final failure):
        state = state.copyWith(isSaving: false, failure: failure);
        return false;
    }
  }

  Future<bool> revokeAllSessions() async {
    if (state.isRevokingSessions) return false;
    state = state.copyWith(isRevokingSessions: true, clearFailure: true);

    final result = await ref.read(authRepositoryProvider).revokeAllSessions();
    switch (result) {
      case Success():
        await ref.read(sessionProvider.notifier).signOutAndClearScope();
        state = state.copyWith(isRevokingSessions: false);
        return true;
      case Failed(:final failure):
        state = state.copyWith(isRevokingSessions: false, failure: failure);
        return false;
    }
  }
}

final profileViewModelProvider =
    NotifierProvider<ProfileViewModel, ProfileFormState>(ProfileViewModel.new);
