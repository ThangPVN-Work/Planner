import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/layout/content_constraints.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../view_models/workspace_view_model.dart';

class JoinWorkspaceView extends ConsumerStatefulWidget {
  const JoinWorkspaceView({super.key});

  @override
  ConsumerState<JoinWorkspaceView> createState() => _JoinWorkspaceViewState();
}

class _JoinWorkspaceViewState extends ConsumerState<JoinWorkspaceView> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workspaceViewModelProvider);

    return SingleChildScrollView(
      child: ContentConstraints(
        maxWidth: 560,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.warmDivider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const PipMascotBadge(boxSize: 42, mascotSize: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.workspacesThamGiaWorkspaceBangMa,
                          style: AppTypography.h3,
                        ),
                        Text(
                          AppStrings.workspacesNhapMaJoinCode10KyTu,
                          style: AppTypography.bodyS,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                AppStrings.workspacesMaJoinCode10KyTu,
                style: AppTypography.labelM,
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                maxLength: 10,
                decoration: const InputDecoration(
                  hintText: AppStrings.workspacesViDuPln7k9m2qx,
                  counterText: '',
                ),
              ),
              if (state.failure != null) ...[
                const SizedBox(height: 12),
                Text(
                  state.failure!.message,
                  style: AppTypography.bodyS.copyWith(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  AppButton(
                    label: AppStrings.commonBack,
                    variant: AppButtonVariant.outline,
                    onPressed: () => context.go(AppRoutes.workspaces),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: AppStrings.workspacesThamGiaNgay,
                      svgIcon: PlannerAssets.iconUserPlus,
                      isLoading: state.isBusy,
                      onPressed: () async {
                        final joined = await ref
                            .read(workspaceViewModelProvider.notifier)
                            .joinByCode(_codeController.text);
                        if (joined != null && context.mounted) {
                          context.go(AppRoutes.workspaceTasks(joined.id));
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AcceptInvitationView extends ConsumerStatefulWidget {
  const AcceptInvitationView({super.key});

  @override
  ConsumerState<AcceptInvitationView> createState() =>
      _AcceptInvitationViewState();
}

class _AcceptInvitationViewState extends ConsumerState<AcceptInvitationView> {
  final _manualTokenCtrl = TextEditingController();
  String? _capturedToken;

  @override
  void initState() {
    super.initState();
    _capturedToken = ref
        .read(pendingDestinationStoreProvider)
        .consumeInvitationToken();
  }

  @override
  void dispose() {
    _manualTokenCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workspaceViewModelProvider);
    final hasCaptured = _capturedToken != null && _capturedToken!.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.canvasWarm,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.warmDivider),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PipMascotBadge(boxSize: 48, mascotSize: 38),
                const SizedBox(height: 16),
                Text(
                  AppStrings.workspacesXacNhanLoiMoiWorkspace,
                  style: AppTypography.h2,
                ),
                const SizedBox(height: 6),
                Text(
                  hasCaptured
                      ? AppStrings.workspacesMaLoiMoiMotLanDaDuoc
                      : AppStrings.workspacesDanMaTokenLoiMoiMotLan,
                  style: AppTypography.bodyS,
                ),
                if (!hasCaptured) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _manualTokenCtrl,
                    decoration: const InputDecoration(
                      hintText: AppStrings.workspacesNhapTokenLoiMoi,
                    ),
                  ),
                ],
                if (state.failure != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    state.failure!.message,
                    style: AppTypography.bodyS.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Row(
                  children: [
                    AppButton(
                      label: AppStrings.workspacesVeDanhSachWs,
                      variant: AppButtonVariant.outline,
                      onPressed: () => context.go(AppRoutes.workspaces),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label: AppStrings.workspacesChapNhanLoiMoi,
                        isLoading: state.isBusy,
                        onPressed: () async {
                          final token = hasCaptured
                              ? _capturedToken!
                              : _manualTokenCtrl.text;
                          final joined = await ref
                              .read(workspaceViewModelProvider.notifier)
                              .acceptInvitation(token);
                          if (joined != null && context.mounted) {
                            context.go(AppRoutes.workspaceTasks(joined.id));
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
