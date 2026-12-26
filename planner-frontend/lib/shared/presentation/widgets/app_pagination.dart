import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import 'app_button.dart';

class AppLoadMoreBar extends StatelessWidget {
  const AppLoadMoreBar({
    super.key,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onLoadMore,
    this.loadedCount,
  });

  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback onLoadMore;
  final int? loadedCount;

  @override
  Widget build(BuildContext context) {
    if (!hasMore && loadedCount == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (loadedCount != null) ...[
            Text(
              AppStrings.appDangHienThiMuc(loadedCount),
              style: AppTypography.bodyS.copyWith(color: AppColors.slateMuted),
            ),
            if (hasMore) const SizedBox(width: 12),
          ],
          if (hasMore)
            AppButton(
              label: AppStrings.appTaiThem,
              variant: AppButtonVariant.outline,
              size: AppButtonSize.sm,
              isLoading: isLoadingMore,
              onPressed: onLoadMore,
            ),
        ],
      ),
    );
  }
}
