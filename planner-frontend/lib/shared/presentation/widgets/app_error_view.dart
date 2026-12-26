import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/error/failure.dart';
import 'app_button.dart';
import 'planner_svg_icon.dart';

class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.failure,
    this.onRetry,
    this.title = AppStrings.appKhongTheTaiDuLieu,
  });

  final Failure failure;
  final VoidCallback? onRetry;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.warmDivider),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.coralSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const PlannerSvgIcon(
                  PlannerAssets.iconAlertTriangle,
                  size: 22,
                  color: AppColors.coralDark,
                ),
              ),
              const SizedBox(height: 14),
              Text(title, style: AppTypography.h4, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(
                failure.message,
                style: AppTypography.bodyS,
                textAlign: TextAlign.center,
              ),
              if (failure.correlationId != null) ...[
                const SizedBox(height: 6),
                SelectableText(
                  'Correlation ID: ${failure.correlationId}',
                  style: AppTypography.bodyS.copyWith(
                    fontSize: 11,
                    color: AppColors.slateMuted,
                  ),
                ),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                AppButton(
                  label: AppStrings.commonRetry,
                  svgIcon: PlannerAssets.iconRefreshCw,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
