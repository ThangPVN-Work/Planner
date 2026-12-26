import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';

/// Low-contrast dot grid background to orient spatial panning without clutter.
final class GraphDotGridPainter extends CustomPainter {
  const GraphDotGridPainter({this.spacing = 24});

  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.warmBorder.withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    for (double x = spacing / 2; x < size.width; x += spacing) {
      for (double y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.15, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant GraphDotGridPainter oldDelegate) =>
      oldDelegate.spacing != spacing;
}
