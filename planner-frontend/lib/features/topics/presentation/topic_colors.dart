import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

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
};
