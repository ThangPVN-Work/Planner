import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/entities/workspace_graph.dart';
import '../../domain/services/graph_layout_engine.dart';

final class GraphEdgePainter extends CustomPainter {
  const GraphEdgePainter({
    required this.edges,
    required this.activeEdgeIds,
    required this.hasActiveFocus,
  });

  final List<RoutedGraphEdge> edges;
  final Set<String> activeEdgeIds;
  final bool hasActiveFocus;

  @override
  void paint(Canvas canvas, Size size) {
    // Paint inactive edges first, then active edges on top for crisp layering.
    for (final routed in edges) {
      if (hasActiveFocus && activeEdgeIds.contains(routed.edge.id)) continue;
      _paintEdge(
        canvas,
        routed,
        isHighlighted: false,
        isDimmed: hasActiveFocus,
      );
    }

    if (hasActiveFocus) {
      for (final routed in edges) {
        if (!activeEdgeIds.contains(routed.edge.id)) continue;
        _paintEdge(canvas, routed, isHighlighted: true, isDimmed: false);
      }
    }
  }

  void _paintEdge(
    Canvas canvas,
    RoutedGraphEdge routed, {
    required bool isHighlighted,
    required bool isDimmed,
  }) {
    final isMention = routed.edge.kind == GraphEdgeKind.mentions;
    final baseColor = isHighlighted ? AppColors.tealDeep : AppColors.slateMuted;
    final alpha = isHighlighted ? 0.95 : (isDimmed ? 0.16 : 0.48);

    final paint = Paint()
      ..color = baseColor.withValues(alpha: alpha)
      ..strokeWidth = isHighlighted ? 2.4 : 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(routed.start.x, routed.start.y)
      ..cubicTo(
        routed.control1.x,
        routed.control1.y,
        routed.control2.x,
        routed.control2.y,
        routed.end.x,
        routed.end.y,
      );

    if (isMention) {
      _drawDashedPath(canvas, path, paint);
    } else {
      canvas.drawPath(path, paint);
    }

    _drawArrowHead(
      canvas,
      tip: Offset(routed.end.x, routed.end.y),
      from: Offset(routed.control2.x, routed.control2.y),
      color: baseColor.withValues(alpha: alpha),
      size: isHighlighted ? 7.5 : 6.0,
    );
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint) {
    const dashLength = 5.0;
    const gapLength = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gapLength;
      }
    }
  }

  void _drawArrowHead(
    Canvas canvas, {
    required Offset tip,
    required Offset from,
    required Color color,
    required double size,
  }) {
    final angle = math.atan2(tip.dy - from.dy, tip.dx - from.dx);
    const spread = 0.48;
    final p1 = Offset(
      tip.dx - size * math.cos(angle - spread),
      tip.dy - size * math.sin(angle - spread),
    );
    final p2 = Offset(
      tip.dx - size * math.cos(angle + spread),
      tip.dy - size * math.sin(angle + spread),
    );

    final arrowPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();

    canvas.drawPath(
      arrowPath,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant GraphEdgePainter oldDelegate) =>
      oldDelegate.edges != edges ||
      oldDelegate.activeEdgeIds != activeEdgeIds ||
      oldDelegate.hasActiveFocus != hasActiveFocus;
}
