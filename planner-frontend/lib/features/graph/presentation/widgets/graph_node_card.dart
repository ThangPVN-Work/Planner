import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/entities/workspace_graph.dart';

final class GraphNodeCard extends StatelessWidget {
  const GraphNodeCard({
    super.key,
    required this.node,
    required this.width,
    required this.height,
    required this.isSelected,
    required this.isHighlighted,
    required this.isDimmed,
    required this.onHoverChanged,
    required this.onTap,
  });

  final WorkspaceGraphNode node;
  final double width;
  final double height;
  final bool isSelected;
  final bool isHighlighted;
  final bool isDimmed;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = isSelected
        ? AppColors.tealDeep
        : (isHighlighted ? AppColors.tealPrimary : _semanticBorderColor(node));

    final borderWidth = isSelected ? 2.0 : (isHighlighted ? 1.5 : 1.0);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      opacity: isDimmed ? 0.28 : 1.0,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => onHoverChanged(true),
        onExit: (_) => onHoverChanged(false),
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: width,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.tealSoft : AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor, width: borderWidth),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppColors.tealPrimary.withValues(alpha: 0.16)
                      : const Color(0x0A0F172A),
                  blurRadius: isSelected ? 14 : 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: switch (node.kind) {
              GraphNodeKind.topic => _TopicNodeBody(node: node),
              GraphNodeKind.task => _TaskNodeBody(node: node),
              GraphNodeKind.member => _MemberNodeBody(node: node),
            },
          ),
        ),
      ),
    );
  }

  static Color _semanticBorderColor(WorkspaceGraphNode node) {
    if (node.kind == GraphNodeKind.task && node.overdue) {
      return AppColors.danger.withValues(alpha: 0.45);
    }
    return AppColors.coolBorder;
  }
}

final class _TopicNodeBody extends StatelessWidget {
  const _TopicNodeBody({required this.node});

  final WorkspaceGraphNode node;

  @override
  Widget build(BuildContext context) {
    final taskCount = node.taskCount ?? 0;
    final progress = node.progress ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.tealPrimary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              AppStrings.graphTopic,
              style: AppTypography.labelS.copyWith(
                fontSize: 10,
                letterSpacing: 0.6,
                color: AppColors.tealDeep,
              ),
            ),
            const Spacer(),
            _TabularCountPill(text: AppStrings.graphTaskCount(taskCount)),
          ],
        ),
        Tooltip(
          message: node.label,
          waitDuration: const Duration(milliseconds: 350),
          child: Text(
            node.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.h4.copyWith(
              fontSize: 13.5,
              height: 1.25,
              color: AppColors.slateCharcoal,
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: (progress / 100).clamp(0.0, 1.0),
                  minHeight: 4,
                  backgroundColor: AppColors.surfaceMuted,
                  color: AppColors.tealPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              AppStrings.formatPercent(progress),
              style: AppTypography.labelS.copyWith(
                fontSize: 11,
                color: AppColors.slateSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

final class _TaskNodeBody extends StatelessWidget {
  const _TaskNodeBody({required this.node});

  final WorkspaceGraphNode node;

  @override
  Widget build(BuildContext context) {
    final status = node.status ?? GraphTaskStatus.todo;
    final progress = node.progress ?? 0;
    final (statusLabel, statusBg, statusFg) = _statusStyle(
      status,
      node.overdue,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              node.subtitle ?? AppStrings.graphTask,
              style: AppTypography.labelS.copyWith(
                fontSize: 11,
                color: AppColors.slateSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                statusLabel,
                style: AppTypography.labelS.copyWith(
                  fontSize: 10.5,
                  color: statusFg,
                ),
              ),
            ),
          ],
        ),
        Tooltip(
          message: node.label,
          waitDuration: const Duration(milliseconds: 350),
          child: Text(
            node.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelM.copyWith(
              fontSize: 13,
              height: 1.3,
              color: AppColors.slateCharcoal,
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: (progress / 100).clamp(0.0, 1.0),
                  minHeight: 4,
                  backgroundColor: AppColors.surfaceMuted,
                  color: status == GraphTaskStatus.done
                      ? AppColors.success
                      : (node.overdue
                            ? AppColors.danger
                            : AppColors.tealPrimary),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              AppStrings.formatPercent(progress),
              style: AppTypography.labelS.copyWith(
                fontSize: 11,
                color: AppColors.slateSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }

  static (String, Color, Color) _statusStyle(
    GraphTaskStatus status,
    bool overdue,
  ) {
    if (overdue && status != GraphTaskStatus.done) {
      return (AppStrings.graphQuaHan, AppColors.dangerSoft, AppColors.danger);
    }
    return switch (status) {
      GraphTaskStatus.todo => (
        AppStrings.statusTodo,
        AppColors.surfaceMuted,
        AppColors.slateSecondary,
      ),
      GraphTaskStatus.inProgress => (
        AppStrings.graphDangLam,
        AppColors.tealBadgeBg,
        AppColors.tealDeep,
      ),
      GraphTaskStatus.inReview => (
        AppStrings.graphChoDuyet,
        AppColors.butterSoft,
        AppColors.amberStrong,
      ),
      GraphTaskStatus.done => (
        AppStrings.graphHoanTat,
        AppColors.successSoft,
        AppColors.successDark,
      ),
    };
  }
}

final class _MemberNodeBody extends StatelessWidget {
  const _MemberNodeBody({required this.node});

  final WorkspaceGraphNode node;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(node.label);
    final taskCount = node.taskCount ?? 0;

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.tealPillBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            initials,
            style: AppTypography.labelM.copyWith(
              color: AppColors.tealDeep,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Tooltip(
                message: node.label,
                waitDuration: const Duration(milliseconds: 350),
                child: Text(
                  node.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelM.copyWith(
                    fontSize: 13,
                    color: AppColors.slateCharcoal,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AppStrings.graphCongViec2(taskCount),
                style: AppTypography.bodyS.copyWith(
                  fontSize: 11.5,
                  color: AppColors.slateSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    final list = parts.toList(growable: false);
    if (list.isEmpty) return '?';
    if (list.length == 1) return list.first.substring(0, 1).toUpperCase();
    return '${list.first[0]}${list.last[0]}'.toUpperCase();
  }
}

final class _TabularCountPill extends StatelessWidget {
  const _TabularCountPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: AppTypography.labelS.copyWith(
          fontSize: 10.5,
          color: AppColors.slateSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
