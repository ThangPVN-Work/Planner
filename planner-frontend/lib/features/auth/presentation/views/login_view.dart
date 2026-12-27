import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/core_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';
import '../view_models/login_view_model.dart';

class LoginView extends ConsumerWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loginState = ref.watch(loginViewModelProvider);
    final sessionState = ref.watch(sessionProvider);
    final startupError = ref.watch(firebaseStartupErrorProvider);
    final vm = ref.read(loginViewModelProvider.notifier);
    final firebaseReady = vm.isFirebaseConfigured && startupError == null;
    final busy = loginState.isSubmitting || sessionState.isLoading;

    final error = loginState.failure?.message ?? sessionState.failure?.message;
    final desktop = MediaQuery.sizeOf(context).width >= 960;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Row(
        children: [
          if (desktop)
            SizedBox(
              width: MediaQuery.sizeOf(context).width * 560 / 1440,
              child: ColoredBox(
                color: AppColors.tealPrimary,
                child: LayoutBuilder(
                  builder: (context, size) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: size.maxHeight),
                      child: Padding(
                        padding: const EdgeInsets.all(48),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const _Brand(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  AppStrings.authCongViecRoRangCaNhomCung,
                                  style: TextStyle(
                                    fontSize: 32,
                                    height: 1.45,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  AppStrings.authMotNoiDeLapKeHoachTheo,
                                  style: AppTypography.bodyL.copyWith(
                                    color: AppColors.slateCharcoal,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                for (final item in [
                                  (
                                    'PLN-2',
                                    AppStrings.appDangNhapBangGoogleFirebase,
                                    0.6,
                                    AppStrings.authQuaHan09122026,
                                    'TP',
                                  ),
                                  (
                                    'PLN-3',
                                    AppStrings.appVerifyFirebaseIdTokenOBackend,
                                    1.0,
                                    '18/12/2026',
                                    'MA',
                                  ),
                                ])
                                  Container(
                                    width: 324,
                                    height: 178,
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.butterBannerBg,
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.slateCharcoal
                                              .withValues(alpha: 0.06),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              item.$1,
                                              style: AppTypography.labelS
                                                  .copyWith(
                                                    color: AppColors
                                                        .slateSecondary,
                                                  ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              AppStrings.priorityHigh,
                                              style: AppTypography.labelS
                                                  .copyWith(
                                                    color: AppColors.tealDeep,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          item.$2,
                                          style: AppTypography.labelM,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          item.$3 < 1
                                              ? AppStrings
                                                    .authAuthenticationBackend
                                              : AppStrings
                                                    .authAuthenticationBackendApi,
                                          style: AppTypography.labelS.copyWith(
                                            color: AppColors.slateSecondary,
                                          ),
                                        ),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: item.$3,
                                            minHeight: 5,
                                            color: AppColors.tealPrimary,
                                            backgroundColor:
                                                AppColors.tealBadgeBg,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            Text(
                                              item.$4,
                                              style: AppTypography.labelS
                                                  .copyWith(
                                                    color: item.$3 < 1
                                                        ? AppColors.coralDark
                                                        : AppColors.slateBody,
                                                  ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              item.$5,
                                              style: AppTypography.labelS
                                                  .copyWith(
                                                    color: AppColors.tealDeep,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const Text(AppStrings.authBoardListCalendarGantt),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) => Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - value)),
                      child: child,
                    ),
                  ),
                  child: SizedBox(
                    width: 400,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!desktop) const _Brand(),
                        const SizedBox(height: 24),
                        const Text(
                          AppStrings.authChaoMungDenPlanner,
                          style: TextStyle(
                            fontSize: 31,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          AppStrings.authDangNhapDeTiepTucCongViec,
                          style: AppTypography.bodyL,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: OutlinedButton.icon(
                            icon: const PlannerSvgIcon(
                              PlannerAssets.iconGoogle,
                              size: 20,
                            ),
                            onPressed: busy || !firebaseReady
                                ? null
                                : vm.signInWithGoogle,
                            label: Text(
                              busy
                                  ? AppStrings.authDangDangNhap
                                  : AppStrings.authTiepTucVoiGoogle,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          AppStrings.authSuDungTaiKhoanGoogleDeDang,
                          style: AppTypography.bodyS,
                          textAlign: TextAlign.center,
                        ),
                        if (error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            error,
                            style: const TextStyle(color: AppColors.danger),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        if (!firebaseReady) ...[
                          const SizedBox(height: 20),
                          AppButton(
                            label: AppStrings.authXemTruocGiaoDienMauDemoMode,
                            onPressed: vm.enterDemoPreview,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const PlannerSvgIcon(PlannerAssets.mascotPip30, size: 40),
      const SizedBox(width: 12),
      Text(AppStrings.appName, style: AppTypography.h2),
    ],
  );
}
