import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/presentation/widgets/app_button.dart';
import '../../domain/entities/workspace_graph.dart';

final class GraphInspectorPanel extends StatelessWidget {
  const GraphInspectorPanel({
    super.key,
    required this.node,
    required this.connectedNodes,
    required this.onClose,
    required this.onSelectNode,
    this.onOpenTask,
    this.onOpenTopicBoard,
  });

  final WorkspaceGraphNode node;
  final List<WorkspaceGraphNode> connectedNodes;
  final VoidCallback onClose;
  final ValueChanged<String> onSelectNode;
  final VoidCallback? onOpenTask;
  final VoidCallback? onOpenTopicBoard;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.coolBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F172A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
            child: Row(
              children: [
                _KindBadge(kind: node.kind),
                const Spacer(),
                Tooltip(
                  message: AppStrings.graphDongEsc,
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: AppColors.slateSecondary,
                    visualDensity: VisualDensity.compact,
                    onPressed: onClose,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.subtleBorder),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (node.subtitle != null && node.subtitle!.isNotEmpty) ...[
                    Text(
                      node.subtitle!,
                      style: AppTypography.labelS.copyWith(
                        color: AppColors.slateSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    node.label,
                    style: AppTypography.h3.copyWith(
                      color: AppColors.slateCharcoal,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _MetricsSummary(node: node),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.graphLienKetTrucTiep(connectedNodes.length),
                    style: AppTypography.labelS.copyWith(
                      fontSize: 10.5,
                      letterSpacing: 0.6,
                      color: AppColors.slateLabel,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (connectedNodes.isEmpty)
                    Text(
                      AppStrings.graphKhongCoLienKetNaoTrongBo,
                      style: AppTypography.bodyS.copyWith(
                        color: AppColors.slateMuted,
                      ),
                    )
                  else
                    ...connectedNodes.map(
                      (peer) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _ConnectedPeerTile(
                          node: peer,
                          onTap: () => onSelectNode(peer.id),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (onOpenTask != null || onOpenTopicBoard != null) ...[
            const Divider(height: 1, color: AppColors.subtleBorder),
            Padding(
              padding: const EdgeInsets.all(14),
              child: AppButton(
                label: onOpenTask != null
                    ? AppStrings.graphMoChiTietCongViec
                    : AppStrings.graphXemTrongKanbanBoard,
                leading: const Icon(
                  Icons.open_in_new_rounded,
                  size: 16,
                  color: AppColors.surface,
                ),
                expand: true,
                onPressed: onOpenTask ?? onOpenTopicBoard,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

final class _KindBadge extends StatelessWidget {
  const _KindBadge({required this.kind});

  final GraphNodeKind kind;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (kind) {
      GraphNodeKind.topic => (
        AppStrings.graphChuDeTopic,
        AppColors.tealBadgeBg,
        AppColors.tealDeep,
      ),
      GraphNodeKind.task => (
        AppStrings.graphCongViecTask,
        AppColors.surfaceMuted,
        AppColors.slateCharcoal,
      ),
      GraphNodeKind.member => (
        AppStrings.graphThanhVien,
        AppColors.infoSkyBg,
        AppColors.infoSkyText,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppTypography.labelS.copyWith(color: fg, fontSize: 11.5),
      ),
    );
  }
}

final class _MetricsSummary extends StatelessWidget {
  const _MetricsSummary({required this.node});

  final WorkspaceGraphNode node;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[];
    if (node.progress != null) {
      rows.add((AppStrings.graphTienDo, '${node.progress}%'));
    }
    if (node.taskCount != null) {
      rows.add((AppStrings.graphSoCongViec, '${node.taskCount}'));
    }
    if (node.status != null) {
      rows.add((AppStrings.graphTrangThai, _statusName(node.status!)));
    }
    if (node.dueAt != null) {
      final d = node.dueAt!.toLocal();
      final formatted =
          '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
      rows.add((
        AppStrings.graphHanChot,
        node.overdue ? AppStrings.graphQuaHan2(formatted) : formatted,
      ));
    }

    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.subtleBorder),
      ),
      child: Column(
        children: rows
            .map(
              (entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.$1,
                      style: AppTypography.bodyS.copyWith(
                        color: AppColors.slateSecondary,
                      ),
                    ),
                    Text(
                      entry.$2,
                      style: AppTypography.labelM.copyWith(
                        fontSize: 12.5,
                        color:
                            node.overdue && entry.$1 == AppStrings.graphHanChot
                            ? AppColors.danger
                            : AppColors.slateCharcoal,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(growable: false),
      ),
    );
  }

  static String _statusName(GraphTaskStatus status) => switch (status) {
    GraphTaskStatus.todo => AppStrings.statusTodo,
    GraphTaskStatus.inProgress => AppStrings.graphDangThucHien,
    GraphTaskStatus.inReview => AppStrings.graphChoDuyet,
    GraphTaskStatus.done => AppStrings.graphHoanTat,
  };
}

final class _ConnectedPeerTile extends StatelessWidget {
  const _ConnectedPeerTile({required this.node, required this.onTap});

  final WorkspaceGraphNode node;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (node.kind) {
      GraphNodeKind.topic => Icons.folder_outlined,
      GraphNodeKind.task => Icons.check_circle_outline_rounded,
      GraphNodeKind.member => Icons.person_outline_rounded,
    };

    return Material(
      color: AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.subtleBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: AppColors.tealDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  node.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyS.copyWith(
                    color: AppColors.slateCharcoal,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: AppColors.slateMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
