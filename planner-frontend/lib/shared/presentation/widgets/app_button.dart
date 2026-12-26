import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import 'planner_svg_icon.dart';

enum AppButtonVariant {
  primary,
  secondaryCoral,
  accentYellow,
  outline,
  ghost,
  softDanger,
}

enum AppButtonSize { sm, md, lg }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.md,
    this.svgIcon,
    this.leading,
    this.isLoading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final String? svgIcon;
  final Widget? leading;
  final bool isLoading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final mobile = MediaQuery.sizeOf(context).width < 768;
    final height = mobile
        ? 48.0
        : switch (size) {
            AppButtonSize.sm => 32.0,
            AppButtonSize.md => 40.0,
            AppButtonSize.lg => 48.0,
          };
    final horizontalPadding = switch (size) {
      AppButtonSize.sm => 12.0,
      AppButtonSize.md => 16.0,
      AppButtonSize.lg => 22.0,
    };
    final radius = BorderRadius.circular(6);

    final (bg, fg, borderColor) = _colors(enabled);

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox.square(
            dimension: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          ),
          const SizedBox(width: 8),
        ] else if (leading != null) ...[
          leading!,
          const SizedBox(width: 8),
        ] else if (svgIcon != null) ...[
          PlannerSvgIcon(
            svgIcon!,
            size: size == AppButtonSize.sm ? 13 : 15,
            color: svgIcon == PlannerAssets.iconGoogle ? null : fg,
          ),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.button.copyWith(
              fontSize: size == AppButtonSize.sm ? 12 : 13.5,
              color: fg,
            ),
          ),
        ),
      ],
    );

    final button = Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor, width: 1.3),
      ),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: radius,
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          alignment: expand ? Alignment.center : null,
          child: content,
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }

  (Color, Color, Color?) _colors(bool enabled) {
    if (!enabled) {
      return (AppColors.disabledBg, AppColors.slateMuted, null);
    }
    return switch (variant) {
      AppButtonVariant.primary => (
        AppColors.tealPrimary,
        AppColors.slateCharcoal,
        null,
      ),
      AppButtonVariant.secondaryCoral => (
        AppColors.coralSecondary,
        Colors.white,
        null,
      ),
      AppButtonVariant.accentYellow => (
        AppColors.butterYellow,
        AppColors.slateCharcoal,
        null,
      ),
      AppButtonVariant.outline => (
        AppColors.surface,
        AppColors.slateCharcoal,
        AppColors.warmBorder,
      ),
      AppButtonVariant.ghost => (Colors.transparent, AppColors.tealDark, null),
      AppButtonVariant.softDanger => (
        AppColors.coralBadgeBg,
        AppColors.coralSecondary,
        null,
      ),
    };
  }
}
