import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_error_view.dart';
import '../../../../shared/presentation/widgets/app_loading.dart';

class GithubCallbackView extends ConsumerStatefulWidget {
  const GithubCallbackView({
    super.key,
    required this.stateParam,
    required this.installationId,
  });

  final String? stateParam;
  final String? installationId;

  @override
  ConsumerState<GithubCallbackView> createState() => _GithubCallbackViewState();
}

class _GithubCallbackViewState extends ConsumerState<GithubCallbackView> {
  bool _running = true;
  Failure? _failure;
  String? _completedWorkspaceId;

  @override
  void initState() {
    super.initState();
    Future.microtask(_complete);
  }

  Future<void> _complete() async {
    setState(() {
      _running = true;
      _failure = null;
    });
    final result = await ref
        .read(completeInstallationUseCaseProvider)
        .execute(
          state: widget.stateParam ?? '',
          installationId: widget.installationId ?? '',
        );
    if (!mounted) return;
    switch (result) {
      case Success(:final value):
        ref.invalidate(accountWorkspacesProvider);
        ref.invalidate(activeWorkspaceProvider(value.workspaceId));
        setState(() {
          _running = false;
          _completedWorkspaceId = value.workspaceId;
        });
      case Failed(:final failure):
        setState(() {
          _running = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_running) {
      return const Scaffold(
        backgroundColor: AppColors.canvasWarm,
        body: AppLoadingView(
          message: AppStrings.githubIntegrationsDangXacMinhQuyenCaiDatGithub,
        ),
      );
    }

    if (_failure != null) {
      return Scaffold(
        backgroundColor: AppColors.canvasWarm,
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppErrorView(
                title:
                    AppStrings.githubIntegrationsKhongTheHoanTatLienKetGithub,
                failure: _failure!,
                onRetry: _complete,
              ),
              const SizedBox(height: 16),
              AppButton(
                label: AppStrings.appVeDanhSachWorkspace,
                variant: AppButtonVariant.outline,
                onPressed: () => context.go(AppRoutes.workspaces),
              ),
            ],
          ),
        ),
      );
    }

    final wsId = _completedWorkspaceId!;
    return Scaffold(
      backgroundColor: AppColors.canvasWarm,
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.warmDivider),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.githubIntegrationsDaXacThucGithubApp,
                style: AppTypography.h2,
              ),
              const SizedBox(height: 8),
              Text(
                AppStrings.githubIntegrationsPhienCaiDatDaDuocXacNhan,
                textAlign: TextAlign.center,
                style: AppTypography.bodyS,
              ),
              const SizedBox(height: 20),
              AppButton(
                label: AppStrings.githubIntegrationsMoQuanLyGithubRepositories,
                expand: true,
                onPressed: () =>
                    context.go(AppRoutes.workspaceRepositories(wsId)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
