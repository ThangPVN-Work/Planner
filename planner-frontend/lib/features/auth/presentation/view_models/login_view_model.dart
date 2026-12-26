import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/di/repository_providers.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';

final class LoginState {
  const LoginState({this.isSubmitting = false, this.failure});

  final bool isSubmitting;
  final Failure? failure;

  LoginState copyWith({
    bool? isSubmitting,
    Failure? failure,
    bool clearFailure = false,
  }) => LoginState(
    isSubmitting: isSubmitting ?? this.isSubmitting,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

final class LoginViewModel extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  bool get isFirebaseConfigured =>
      ref.read(authRepositoryProvider).isFirebaseConfigured;

  Future<void> signInWithGoogle() async {
    if (state.isSubmitting) return;
    state = state.copyWith(isSubmitting: true, clearFailure: true);

    final result = await ref.read(authRepositoryProvider).signInWithGoogle();
    switch (result) {
      case Success():
        state = state.copyWith(isSubmitting: false, clearFailure: true);
      case Failed(:final failure):
        if (failure.code == FailureCodes.authCancelled) {
          state = state.copyWith(isSubmitting: false, clearFailure: true);
        } else {
          state = state.copyWith(isSubmitting: false, failure: failure);
        }
    }
  }

  void enterDemoPreview() {
    ref.read(demoModeProvider.notifier).enableDemoPreview();
  }
}

final loginViewModelProvider = NotifierProvider<LoginViewModel, LoginState>(
  LoginViewModel.new,
);
