import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import 'planner_svg_icon.dart';

class AppPillBadge extends StatelessWidget {
  const AppPillBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.dotColor,
    this.svgIcon,
    this.borderRadius = 6,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    this.borderColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? dotColor;
  final String? svgIcon;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;

  factory AppPillBadge.status({required String statusApiValue, int? progress}) {
    switch (statusApiValue) {
      case 'in_progress':
        return AppPillBadge(
          label: progress != null
              ? AppStrings.appInProgress(progress)
              : AppStrings.statusInProgress,
          backgroundColor: AppColors.tealBadgeBg,
          foregroundColor: AppColors.tealDeep,
          dotColor: AppColors.tealPrimary,
          borderRadius: 999,
        );
      case 'in_review':
        return AppPillBadge(
          label: progress != null
              ? AppStrings.appInReview(progress)
              : AppStrings.statusInReview,
          backgroundColor: AppColors.butterYellow,
          foregroundColor: AppColors.slateCharcoal,
          dotColor: AppColors.amberStrong,
          borderRadius: 999,
        );
      case 'done':
        return const AppPillBadge(
          label: AppStrings.statusCompleted,
          backgroundColor: AppColors.completedBg,
          foregroundColor: AppColors.successDark,
          dotColor: AppColors.success,
          borderRadius: 999,
        );
      default:
        return const AppPillBadge(
          label: AppStrings.statusTodo,
          backgroundColor: AppColors.creamBase,
          foregroundColor: AppColors.slateCharcoal,
          dotColor: AppColors.slateMuted,
          borderRadius: 999,
        );
    }
  }

  factory AppPillBadge.topic(String title, {int colorSeed = 0}) {
    final palettes = <(Color, Color)>[
      (AppColors.creamSoft, AppColors.amberStrong),
      (AppColors.tealBadgeBg, AppColors.tealDeep),
      (AppColors.coralSoft, AppColors.coralDark),
      (AppColors.surfaceMuted, AppColors.slateBody),
    ];
    final (bg, fg) = palettes[colorSeed.abs() % palettes.length];
    return AppPillBadge(
      label: title,
      backgroundColor: bg,
      foregroundColor: fg,
      borderRadius: 5,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
    );
  }

  factory AppPillBadge.prProof(String label) {
    return AppPillBadge(
      label: label,
      backgroundColor: AppColors.tealBadgeBg,
      foregroundColor: AppColors.tealDeep,
      svgIcon: PlannerAssets.iconGitPullRequest,
      borderRadius: 6,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    );
  }

  factory AppPillBadge.overdue({String label = AppStrings.graphQuaHan}) {
    return AppPillBadge(
      label: label,
      backgroundColor: AppColors.dangerSoft,
      foregroundColor: AppColors.danger,
      svgIcon: PlannerAssets.iconAlertTriangle,
      borderRadius: 6,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ] else if (svgIcon != null) ...[
            PlannerSvgIcon(svgIcon!, size: 12, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelS.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
