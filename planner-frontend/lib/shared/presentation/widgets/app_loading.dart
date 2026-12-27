import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import 'planner_svg_icon.dart';

class AppLoadingView extends StatefulWidget {
  const AppLoadingView({super.key, this.message = AppStrings.appDangTaiDuLieu});

  final String message;

  @override
  State<AppLoadingView> createState() => _AppLoadingViewState();
}

class _AppLoadingViewState extends State<AppLoadingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  late final Animation<double> _float = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _float,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, -4 * _float.value),
                child: child,
              ),
              child: const PipMascotBadge(
                boxSize: 56,
                mascotSize: 44,
                borderRadius: 16,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 140,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: const LinearProgressIndicator(
                  minHeight: 4,
                  color: AppColors.tealPrimary,
                  backgroundColor: AppColors.tealBadgeBg,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.message,
              style: AppTypography.bodyS.copyWith(color: AppColors.slateBody),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
