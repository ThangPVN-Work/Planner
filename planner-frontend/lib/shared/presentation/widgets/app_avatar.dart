import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.label,
    this.size = 30,
    this.colorIndex,
    this.tooltip,
  });

  final String label;
  final double size;
  final int? colorIndex;
  final String? tooltip;

  static const List<Color> _palette = [
    AppColors.tealPrimary,
    AppColors.coralSecondary,
    AppColors.avatarPurple,
    AppColors.tealDark,
    AppColors.amberStrong,
  ];

  static String initialsOf(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'U';
    final words = trimmed
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length == 1) {
      final first = words.first;
      return first.substring(0, first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = label.length <= 3
        ? label.toUpperCase()
        : initialsOf(label);
    final seed = colorIndex ?? label.hashCode;
    final bg = _palette[seed.abs() % _palette.length];

    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Text(
        initials,
        style: AppTypography.labelS.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: (size * 0.36).clamp(9, 24),
        ),
      ),
    );

    if (tooltip == null || tooltip!.isEmpty) return circle;
    return Tooltip(message: tooltip!, child: circle);
  }
}

class AssigneeAvatarGroup extends StatelessWidget {
  const AssigneeAvatarGroup({
    super.key,
    required this.namesOrIds,
    this.size = 24,
    this.maxVisible = 3,
  });

  final List<String> namesOrIds;
  final double size;
  final int maxVisible;

  @override
  Widget build(BuildContext context) {
    if (namesOrIds.isEmpty) {
      return Text(
        AppStrings.appChuaGiao,
        style: AppTypography.bodyS.copyWith(
          fontSize: 11,
          color: AppColors.slateMuted,
        ),
      );
    }
    final visible = namesOrIds.take(maxVisible).toList();
    final overflow = namesOrIds.length - visible.length;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < visible.length; i++)
          Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 2),
            child: AppAvatar(
              label: visible[i],
              size: size,
              colorIndex: i,
              tooltip: visible[i],
            ),
          ),
        if (overflow > 0) ...[
          const SizedBox(width: 3),
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.avatarSlate,
              shape: BoxShape.circle,
            ),
            child: Text(
              AppStrings.appFormatted(overflow),
              style: AppTypography.labelS.copyWith(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
