import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/session_provider.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/app_loading.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';

class AuthCheckingView extends StatelessWidget {
  const AuthCheckingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.canvasWarm,
      body: AppLoadingView(),
    );
  }
}

class SuspendedAccountView extends ConsumerWidget {
  const SuspendedAccountView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionState = ref.watch(sessionProvider);

    return Scaffold(
      backgroundColor: AppColors.canvasWarm,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.warmDivider),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.coralSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const PlannerSvgIcon(
                    PlannerAssets.iconAlertCircle,
                    size: 26,
                    color: AppColors.coralDark,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  AppStrings.authTaiKhoanDangTamNgung,
                  style: AppTypography.h2,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  sessionState.failure?.message ??
                      AppStrings.authTaiKhoanGoogleCuaBanDaBi,
                  style: AppTypography.bodyM.copyWith(
                    color: AppColors.slateSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: AppStrings.authDangXuatTaiKhoan,
                  variant: AppButtonVariant.secondaryCoral,
                  svgIcon: PlannerAssets.iconLogOut,
                  expand: true,
                  onPressed: () =>
                      ref.read(sessionProvider.notifier).signOutAndClearScope(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SessionBootstrapErrorView extends ConsumerWidget {
  const SessionBootstrapErrorView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionState = ref.watch(sessionProvider);

    return Scaffold(
      backgroundColor: AppColors.canvasWarm,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.warmDivider),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PipMascotBadge(
                  boxSize: 56,
                  mascotSize: 44,
                  borderRadius: 16,
                ),
                const SizedBox(height: 16),
                Text(
                  AppStrings.authChuaTheKetNoiMayChuPlanner,
                  style: AppTypography.h3,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  sessionState.failure?.message ??
                      AppStrings.authPhienGoogleVanHopLeNhungChua,
                  style: AppTypography.bodyS,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: AppStrings.commonSignOut,
                        variant: AppButtonVariant.outline,
                        onPressed: () => ref
                            .read(sessionProvider.notifier)
                            .signOutAndClearScope(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label: AppStrings.authThuKetNoiLai,
                        svgIcon: PlannerAssets.iconRefreshCw,
                        isLoading: sessionState.isLoading,
                        onPressed: () =>
                            ref.read(sessionProvider.notifier).retryBootstrap(),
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
