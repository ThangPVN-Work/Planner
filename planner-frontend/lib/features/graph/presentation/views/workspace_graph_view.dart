import 'package:planner_frontend/core/constants/task_view_modes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../domain/entities/workspace_graph.dart';
import '../../domain/services/graph_layout_engine.dart';
import '../view_models/workspace_graph_controller.dart';
import '../widgets/graph_dot_grid_painter.dart';
import '../widgets/graph_edge_painter.dart';
import '../widgets/graph_inspector_panel.dart';
import '../widgets/graph_node_card.dart';
import '../widgets/graph_state_views.dart';

final class WorkspaceGraphView extends ConsumerStatefulWidget {
  const WorkspaceGraphView({super.key, required this.workspaceId});

  final String workspaceId;

  @override
  ConsumerState<WorkspaceGraphView> createState() => _WorkspaceGraphViewState();
}

final class _WorkspaceGraphViewState extends ConsumerState<WorkspaceGraphView> {
  final TransformationController _transformController =
      TransformationController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _keyboardFocusNode = FocusNode();

  Size _lastViewportSize = Size.zero;
  bool _hasAutoFitted = false;

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_onTransformChanged);
  }

  @override
  void dispose() {
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    _searchController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _onTransformChanged() {
    if (!mounted) return;
    final scale = _transformController.value.getMaxScaleOnAxis();
    ref
        .read(workspaceGraphControllerProvider(widget.workspaceId).notifier)
        .updateZoom(scale);
  }

  void _fitToViewport(GraphLayoutResult layout, Size viewport) {
    if (layout.isEmpty || viewport.width <= 0 || viewport.height <= 0) return;
    final scaleX = viewport.width / layout.canvasWidth;
    final scaleY = viewport.height / layout.canvasHeight;
    final targetScale = math
        .min(1.0, math.min(scaleX, scaleY) * 0.92)
        .clamp(0.35, 2.0);

    final dx = (viewport.width - layout.canvasWidth * targetScale) / 2;
    final dy = (viewport.height - layout.canvasHeight * targetScale) / 2;

    _transformController.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(targetScale, targetScale, 1, 1);
  }

  void _resetView() {
    _transformController.value = Matrix4.identity();
  }

  void _zoomBy(double factor, Size viewport) {
    final current = _transformController.value.getMaxScaleOnAxis();
    final target = (current * factor).clamp(0.35, 2.0);
    final ratio = target / current;
    final center = Offset(viewport.width / 2, viewport.height / 2);

    final next = Matrix4.copy(_transformController.value)
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(ratio, ratio, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);

    _transformController.value = next;
  }

  KeyEventResult _handleKeyEvent(
    FocusNode node,
    KeyEvent event,
    GraphLayoutResult? layout,
  ) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final controller = ref.read(
      workspaceGraphControllerProvider(widget.workspaceId).notifier,
    );

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      controller.clearSelection();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.equal ||
        event.logicalKey == LogicalKeyboardKey.numpadAdd) {
      _zoomBy(1.18, _lastViewportSize);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.minus ||
        event.logicalKey == LogicalKeyboardKey.numpadSubtract) {
      _zoomBy(0.85, _lastViewportSize);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.digit0 && layout != null) {
      _fitToViewport(layout, _lastViewportSize);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final uiState = ref.watch(
      workspaceGraphControllerProvider(widget.workspaceId),
    );
    final controller = ref.read(
      workspaceGraphControllerProvider(widget.workspaceId).notifier,
    );

    final rawGraph = uiState.graphAsync.value;
    final layout = rawGraph != null ? controller.computeLayout(rawGraph) : null;

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (node, event) => _handleKeyEvent(node, event, layout),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _GraphHeader(
              workspaceName: rawGraph?.workspaceName,
              stats: rawGraph?.stats,
              uiState: uiState,
              searchController: _searchController,
              onSearchChanged: controller.setSearchQuery,
              onStatusChanged: controller.setStatusFilter,
              onToggleOverdue: controller.toggleOverdueOnly,
              onToggleMembers: controller.toggleShowMembers,
              onRefresh: controller.load,
            ),
            const SizedBox(height: 14),
            Expanded(
              child: uiState.graphAsync.when(
                loading: () => const GraphSkeletonView(),
                error: (error, _) =>
                    GraphErrorView(error: error, onRetry: controller.load),
                data: (graph) {
                  final computed = layout!;
                  if (computed.isEmpty) {
                    return GraphEmptyView(
                      isFiltered: uiState.filter.hasActiveFilter,
                      onAction: () {
                        if (uiState.filter.hasActiveFilter) {
                          _searchController.clear();
                          controller.clearFilters();
                        } else {
                          context.go(AppRoutes.createTask(widget.workspaceId));
                        }
                      },
                    );
                  }

                  return _PopulatedGraphStage(
                    workspaceId: widget.workspaceId,
                    graph: graph,
                    layout: computed,
                    uiState: uiState,
                    transformController: _transformController,
                    onViewportMeasured: (size) {
                      _lastViewportSize = size;
                      if (!_hasAutoFitted &&
                          size.width > 0 &&
                          size.height > 0) {
                        _hasAutoFitted = true;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _fitToViewport(computed, size);
                        });
                      }
                    },
                    onHoverNode: controller.setHoveredNode,
                    onSelectNode: controller.selectNode,
                    onClearSelection: controller.clearSelection,
                    onZoomIn: () => _zoomBy(1.18, _lastViewportSize),
                    onZoomOut: () => _zoomBy(0.85, _lastViewportSize),
                    onFitView: () =>
                        _fitToViewport(computed, _lastViewportSize),
                    onResetView: _resetView,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _GraphHeader extends StatelessWidget {
  const _GraphHeader({
    required this.workspaceName,
    required this.stats,
    required this.uiState,
    required this.searchController,
    required this.onSearchChanged,
    required this.onStatusChanged,
    required this.onToggleOverdue,
    required this.onToggleMembers,
    required this.onRefresh,
  });

  final String? workspaceName;
  final WorkspaceGraphStats? stats;
  final WorkspaceGraphUiState uiState;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<GraphTaskStatus?> onStatusChanged;
  final VoidCallback onToggleOverdue;
  final VoidCallback onToggleMembers;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workspaceName != null && workspaceName!.isNotEmpty
                      ? AppStrings.graphSoDoLienKet(workspaceName)
                      : AppStrings.graphSoDoLienKetCongViec,
                  style: AppTypography.h2.copyWith(
                    color: AppColors.slateCharcoal,
                  ),
                ),
                const SizedBox(height: 4),
                const GraphLegendBar(),
              ],
            ),
            if (stats != null)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _StatChip(
                    label: AppStrings.graphChuDe,
                    value: stats!.totalTopics,
                  ),
                  _StatChip(
                    label: AppStrings.graphCongViec,
                    value: stats!.totalTasks,
                  ),
                  _StatChip(
                    label: AppStrings.graphThanhVien,
                    value: stats!.totalMembers,
                  ),
                  if (stats!.overdueTasks > 0)
                    _StatChip(
                      label: AppStrings.graphQuaHan,
                      value: stats!.overdueTasks,
                      isDanger: true,
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 240,
              height: 36,
              child: TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                style: AppTypography.bodyS.copyWith(
                  color: AppColors.slateCharcoal,
                ),
                decoration: InputDecoration(
                  hintText: AppStrings.graphTimTopicTaskThanhVien,
                  hintStyle: AppTypography.bodyS.copyWith(
                    color: AppColors.slatePlaceholder,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 17,
                    color: AppColors.slateMuted,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.coolBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.coolBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.tealPrimary),
                  ),
                ),
              ),
            ),
            _FilterPill(
              label: AppStrings.graphTatCa,
              selected: uiState.filter.status == null,
              onTap: () => onStatusChanged(null),
            ),
            _FilterPill(
              label: AppStrings.graphDangLam,
              selected: uiState.filter.status == GraphTaskStatus.inProgress,
              onTap: () => onStatusChanged(
                uiState.filter.status == GraphTaskStatus.inProgress
                    ? null
                    : GraphTaskStatus.inProgress,
              ),
            ),
            _FilterPill(
              label: AppStrings.graphChoDuyet,
              selected: uiState.filter.status == GraphTaskStatus.inReview,
              onTap: () => onStatusChanged(
                uiState.filter.status == GraphTaskStatus.inReview
                    ? null
                    : GraphTaskStatus.inReview,
              ),
            ),
            _FilterPill(
              label: AppStrings.graphHoanTat,
              selected: uiState.filter.status == GraphTaskStatus.done,
              onTap: () => onStatusChanged(
                uiState.filter.status == GraphTaskStatus.done
                    ? null
                    : GraphTaskStatus.done,
              ),
            ),
            _FilterPill(
              label: AppStrings.graphQuaHan,
              selected: uiState.filter.overdueOnly,
              onTap: onToggleOverdue,
              isWarning: true,
            ),
            _FilterPill(
              label: AppStrings.graphThanhVien,
              selected: uiState.filter.showMembers,
              onTap: onToggleMembers,
            ),
            Tooltip(
              message: AppStrings.graphTaiLaiDuLieuDoThi,
              child: IconButton(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                color: AppColors.slateSecondary,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

final class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    this.isDanger = false,
  });

  final String label;
  final int value;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDanger ? AppColors.dangerSoft : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDanger
              ? AppColors.danger.withValues(alpha: 0.35)
              : AppColors.coolBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: AppTypography.labelM.copyWith(
              fontSize: 12.5,
              color: isDanger ? AppColors.danger : AppColors.slateCharcoal,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.bodyS.copyWith(
              fontSize: 12,
              color: isDanger ? AppColors.danger : AppColors.slateSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

final class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isWarning = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isWarning ? AppColors.dangerSoft : AppColors.tealSoft)
        : AppColors.surface;
    final border = selected
        ? (isWarning ? AppColors.danger : AppColors.tealPrimary)
        : AppColors.coolBorder;
    final fg = selected
        ? (isWarning ? AppColors.danger : AppColors.tealDeep)
        : AppColors.slateSecondary;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Text(
            label,
            style: AppTypography.labelS.copyWith(fontSize: 12, color: fg),
          ),
        ),
      ),
    );
  }
}

final class _PopulatedGraphStage extends StatelessWidget {
  const _PopulatedGraphStage({
    required this.workspaceId,
    required this.graph,
    required this.layout,
    required this.uiState,
    required this.transformController,
    required this.onViewportMeasured,
    required this.onHoverNode,
    required this.onSelectNode,
    required this.onClearSelection,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFitView,
    required this.onResetView,
  });

  final String workspaceId;
  final WorkspaceGraph graph;
  final GraphLayoutResult layout;
  final WorkspaceGraphUiState uiState;
  final TransformationController transformController;
  final ValueChanged<Size> onViewportMeasured;
  final ValueChanged<String?> onHoverNode;
  final ValueChanged<String?> onSelectNode;
  final VoidCallback onClearSelection;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onFitView;
  final VoidCallback onResetView;

  @override
  Widget build(BuildContext context) {
    final activeFocusId = uiState.activeFocusNodeId;
    final activeNeighborhood = activeFocusId != null
        ? layout.neighborhoods[activeFocusId]
        : null;
    final hasActiveFocus = activeNeighborhood != null;

    final nodeById = {for (final p in layout.nodes) p.node.id: p.node};
    final selectedNode = uiState.selectedNodeId != null
        ? nodeById[uiState.selectedNodeId!]
        : null;
    final selectedNeighborhood = selectedNode != null
        ? layout.neighborhoods[selectedNode.id]
        : null;
    final connectedNodes = selectedNeighborhood == null
        ? const <WorkspaceGraphNode>[]
        : selectedNeighborhood.nodeIds
              .where((id) => id != selectedNode!.id)
              .map((id) => nodeById[id])
              .whereType<WorkspaceGraphNode>()
              .toList(growable: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final canvasWidth = isWide && selectedNode != null
            ? constraints.maxWidth - 336
            : constraints.maxWidth;
        onViewportMeasured(Size(canvasWidth, constraints.maxHeight));

        final canvasWidget = Container(
          decoration: BoxDecoration(
            color: AppColors.canvasWarm,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.coolBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: const GraphDotGridPainter()),
              ),
              GestureDetector(
                onTap: onClearSelection,
                behavior: HitTestBehavior.translucent,
                child: InteractiveViewer(
                  transformationController: transformController,
                  constrained: false,
                  boundaryMargin: const EdgeInsets.all(240),
                  minScale: 0.35,
                  maxScale: 2.0,
                  child: SizedBox(
                    width: math.max(layout.canvasWidth, canvasWidth),
                    height: math.max(
                      layout.canvasHeight,
                      constraints.maxHeight,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _ColumnHeaders(layout: layout),
                        Positioned.fill(
                          child: CustomPaint(
                            painter: GraphEdgePainter(
                              edges: layout.edges,
                              activeEdgeIds:
                                  activeNeighborhood?.edgeIds ?? const {},
                              hasActiveFocus: hasActiveFocus,
                            ),
                          ),
                        ),
                        ...layout.nodes.map((positioned) {
                          final id = positioned.node.id;
                          final isHighlighted =
                              hasActiveFocus &&
                              activeNeighborhood.nodeIds.contains(id);
                          final isDimmed = hasActiveFocus && !isHighlighted;
                          final isSelected = uiState.selectedNodeId == id;

                          return Positioned(
                            left: positioned.x,
                            top: positioned.y,
                            child: GraphNodeCard(
                              node: positioned.node,
                              width: positioned.width,
                              height: positioned.height,
                              isSelected: isSelected,
                              isHighlighted: isHighlighted,
                              isDimmed: isDimmed,
                              onHoverChanged: (hovering) =>
                                  onHoverNode(hovering ? id : null),
                              onTap: () => onSelectNode(id),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 14,
                bottom: 14,
                child: _ZoomToolbar(
                  zoom: uiState.zoom,
                  onZoomOut: onZoomOut,
                  onZoomIn: onZoomIn,
                  onFitView: onFitView,
                  onResetView: onResetView,
                ),
              ),
              if (!isWide && selectedNode != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 64,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: constraints.maxHeight * 0.55,
                    ),
                    child: GraphInspectorPanel(
                      node: selectedNode,
                      connectedNodes: connectedNodes,
                      onClose: onClearSelection,
                      onSelectNode: (id) => onSelectNode(id),
                      onOpenTask: selectedNode.kind == GraphNodeKind.task
                          ? () => context.go(
                              AppRoutes.taskDetail(
                                workspaceId,
                                selectedNode.entityId,
                              ),
                            )
                          : null,
                      onOpenTopicBoard:
                          selectedNode.kind == GraphNodeKind.topic &&
                              selectedNode.entityId != 'standalone'
                          ? () => context.go(
                              AppRoutes.workspaceTasks(
                                workspaceId,
                                view: TaskViewModes.kanban,
                                topicId: selectedNode.entityId,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        );

        if (isWide && selectedNode != null) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: canvasWidget),
              const SizedBox(width: 16),
              GraphInspectorPanel(
                node: selectedNode,
                connectedNodes: connectedNodes,
                onClose: onClearSelection,
                onSelectNode: (id) => onSelectNode(id),
                onOpenTask: selectedNode.kind == GraphNodeKind.task
                    ? () => context.go(
                        AppRoutes.taskDetail(
                          workspaceId,
                          selectedNode.entityId,
                        ),
                      )
                    : null,
                onOpenTopicBoard:
                    selectedNode.kind == GraphNodeKind.topic &&
                        selectedNode.entityId != 'standalone'
                    ? () => context.go(
                        AppRoutes.workspaceTasks(
                          workspaceId,
                          view: TaskViewModes.kanban,
                          topicId: selectedNode.entityId,
                        ),
                      )
                    : null,
              ),
            ],
          );
        }

        return canvasWidget;
      },
    );
  }
}

final class _ColumnHeaders extends StatelessWidget {
  const _ColumnHeaders({required this.layout});

  final GraphLayoutResult layout;

  @override
  Widget build(BuildContext context) {
    final xByKind = <GraphNodeKind, double>{};
    for (final node in layout.nodes) {
      xByKind.putIfAbsent(node.node.kind, () => node.x);
    }

    return Stack(
      children: [
        if (xByKind.containsKey(GraphNodeKind.topic))
          _ColumnLabel(
            x: xByKind[GraphNodeKind.topic]!,
            text: AppStrings.graphChuDeTopics,
          ),
        if (xByKind.containsKey(GraphNodeKind.task))
          _ColumnLabel(
            x: xByKind[GraphNodeKind.task]!,
            text: AppStrings.graphCongViecTasks,
          ),
        if (xByKind.containsKey(GraphNodeKind.member))
          _ColumnLabel(
            x: xByKind[GraphNodeKind.member]!,
            text: AppStrings.graphThanhVienMembers,
          ),
      ],
    );
  }
}

final class _ColumnLabel extends StatelessWidget {
  const _ColumnLabel({required this.x, required this.text});

  final double x;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: x,
      top: 18,
      child: Text(
        text,
        style: AppTypography.labelS.copyWith(
          fontSize: 10.5,
          letterSpacing: 0.8,
          color: AppColors.slateLabel,
        ),
      ),
    );
  }
}

final class _ZoomToolbar extends StatelessWidget {
  const _ZoomToolbar({
    required this.zoom,
    required this.onZoomOut,
    required this.onZoomIn,
    required this.onFitView,
    required this.onResetView,
  });

  final double zoom;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomIn;
  final VoidCallback onFitView;
  final VoidCallback onResetView;

  @override
  Widget build(BuildContext context) {
    final percent = (zoom * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.coolBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100F172A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToolbarIconBtn(
            tooltip: AppStrings.graphThuNho,
            icon: Icons.remove_rounded,
            onPressed: onZoomOut,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              AppStrings.formatPercent(percent),
              style: AppTypography.labelS.copyWith(
                fontSize: 12,
                color: AppColors.slateCharcoal,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          _ToolbarIconBtn(
            tooltip: AppStrings.graphPhongTo,
            icon: Icons.add_rounded,
            onPressed: onZoomIn,
          ),
          const SizedBox(
            height: 18,
            child: VerticalDivider(width: 12, color: AppColors.subtleBorder),
          ),
          _ToolbarTextBtn(
            tooltip: AppStrings.graphVuaKhungHinh0,
            label: AppStrings.graphFitView,
            onPressed: onFitView,
          ),
          const SizedBox(width: 4),
          _ToolbarTextBtn(
            tooltip: AppStrings.graphDatLai100,
            label: AppStrings.graphReset,
            onPressed: onResetView,
          ),
        ],
      ),
    );
  }
}

final class _ToolbarIconBtn extends StatelessWidget {
  const _ToolbarIconBtn({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        color: AppColors.slateCharcoal,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

final class _ToolbarTextBtn extends StatelessWidget {
  const _ToolbarTextBtn({
    required this.tooltip,
    required this.label,
    required this.onPressed,
  });

  final String tooltip;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Text(
            label,
            style: AppTypography.labelS.copyWith(
              fontSize: 12,
              color: AppColors.tealDeep,
            ),
          ),
        ),
      ),
    );
  }
}
