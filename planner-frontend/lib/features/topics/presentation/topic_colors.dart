import 'package:material_ui/material_ui.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../app/theme/app_colors.dart';

const topicColors = <String, (String, Color, Color)>{
  'butter': (
    AppStrings.topicsButter,
    AppColors.butterBannerBg,
    AppColors.amberBannerText,
  ),
  'teal': (AppStrings.topicsTeal, AppColors.tealBadgeBg, AppColors.tealDeep),
  'green': (
    AppStrings.topicsGreen,
    AppColors.successSoft,
    AppColors.successDark,
  ),
  'coral': (AppStrings.topicsCoral, AppColors.coralSoft, AppColors.coralDark),
  'red': (AppStrings.topicsRed, AppColors.dangerSoft, AppColors.danger),
  'neutral': (
    AppStrings.topicsNeutral,
    AppColors.canvasWarm,
    AppColors.slateBody,
  ),
  'blue': (AppStrings.topicsBlue, Color(0xFFE0F2FE), Color(0xFF0369A1)),
  'indigo': (AppStrings.topicsIndigo, Color(0xFFE0E7FF), Color(0xFF3730A3)),
  'purple': (AppStrings.topicsPurple, Color(0xFFF3E8FF), Color(0xFF7E22CE)),
  'pink': (AppStrings.topicsPink, Color(0xFFFCE7F3), Color(0xFFBE185D)),
  'orange': (AppStrings.topicsOrange, Color(0xFFFFEDD5), Color(0xFFC2410C)),
  'mint': (AppStrings.topicsMint, Color(0xFFD1FAE5), Color(0xFF047857)),
};
