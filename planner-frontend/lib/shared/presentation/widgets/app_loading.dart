import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import 'planner_svg_icon.dart';

class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key, this.message = AppStrings.appDangTaiDuLieu});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PipMascotBadge(boxSize: 48, mascotSize: 38, borderRadius: 14),
          const SizedBox(height: 14),
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.tealPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(message, style: AppTypography.bodyS),
        ],
      ),
    );
  }
}
