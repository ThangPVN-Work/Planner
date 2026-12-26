import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../../../shared/presentation/widgets/planner_svg_icon.dart';

class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});
  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 760;
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const PlannerSvgIcon(PlannerAssets.mascotPip30, size: 88),
        const SizedBox(height: 28),
        Text(
          AppStrings.authCongViecRoRangCaNhomCung,
          style: AppTypography.h1.copyWith(
            fontSize: mobile ? 32 : 44,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          AppStrings.authLapKeHoachTheoDoiTienDo,
          style: AppTypography.bodyL,
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            AppButton(
              label: AppStrings.authBatDau,
              onPressed: () => context.go(AppRoutes.login),
            ),
            AppButton(
              label: AppStrings.authToiDaCoTaiKhoan,
              variant: AppButtonVariant.outline,
              onPressed: () => context.go(AppRoutes.login),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          AppStrings.authDangNhapDuyNhatBangTaiKhoan,
          style: AppTypography.bodyS,
        ),
      ],
    );
    final preview = Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.tealBadgeBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(AppStrings.authMotNoiChoMoiCongViec, style: AppTypography.h3),
          const SizedBox(height: 24),
          for (final item in [
            (
              AppStrings.statusTodo,
              AppStrings.authLenKeHoachChoTuanMoi,
              AppColors.surface,
            ),
            (
              AppStrings.statusInProgress,
              AppStrings.authCungNhomHoanThienYTuong,
              AppColors.butterBannerBg,
            ),
            (
              AppStrings.statusDone,
              AppStrings.authHoanThanhVaChiaSeKetQua,
              AppColors.tealSoft,
            ),
          ])
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: item.$3,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.$1,
                    style: AppTypography.labelS.copyWith(
                      color: AppColors.tealDeep,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(item.$2),
                ],
              ),
            ),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: AppColors.canvasWarm,
      appBar: AppBar(
        title: Row(
          children: [
            const PlannerSvgIcon(PlannerAssets.mascotPip30, size: 28),
            const SizedBox(width: 12),
            Text(AppStrings.appName, style: AppTypography.h4),
          ],
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (_, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Padding(
                padding: EdgeInsets.all(mobile ? 24 : 32),
                child: Center(
                  child: mobile
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [copy, const SizedBox(height: 40), preview],
                        )
                      : Row(
                          children: [
                            Expanded(child: copy),
                            const SizedBox(width: 64),
                            Expanded(child: preview),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
