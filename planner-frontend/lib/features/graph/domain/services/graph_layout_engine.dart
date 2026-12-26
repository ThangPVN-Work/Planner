import 'dart:math' as math;

import '../entities/workspace_graph.dart';

final class GraphPoint {
  const GraphPoint(this.x, this.y);

  final double x;
  final double y;
}

final class PositionedGraphNode {
  const PositionedGraphNode({
    required this.node,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final WorkspaceGraphNode node;
  final double x;
  final double y;
  final double width;
  final double height;

  double get centerX => x + width / 2;
  double get centerY => y + height / 2;
  double get right => x + width;
  double get bottom => y + height;
}

final class RoutedGraphEdge {
  const RoutedGraphEdge({
    required this.edge,
    required this.start,
    required this.control1,
    required this.control2,
    required this.end,
  });

  final WorkspaceGraphEdge edge;
  final GraphPoint start;
  final GraphPoint control1;
  final GraphPoint control2;
  final GraphPoint end;
}

final class GraphNeighborhood {
  const GraphNeighborhood({required this.nodeIds, required this.edgeIds});

  final Set<String> nodeIds;
  final Set<String> edgeIds;
}

final class GraphLayoutResult {
  const GraphLayoutResult({
    required this.nodes,
    required this.edges,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.neighborhoods,
  });

  final List<PositionedGraphNode> nodes;
  final List<RoutedGraphEdge> edges;
  final double canvasWidth;
  final double canvasHeight;
  final Map<String, GraphNeighborhood> neighborhoods;

  bool get isEmpty => nodes.isEmpty;
}

abstract final class GraphLayoutEngine {
  static const double canvasPadding = 56;
  static const double columnGap = 136;
  static const double rowGap = 24;

  static const double topicWidth = 236;
  static const double topicHeight = 88;
  static const double taskWidth = 264;
  static const double taskHeight = 104;
  static const double memberWidth = 228;
  static const double memberHeight = 84;

  /// Filters [graph] according to [filter] while preserving connected context.
  static WorkspaceGraph filterGraph(WorkspaceGraph graph, GraphFilter filter) {
    final normalizedQuery = filter.query.trim().toLowerCase();
    final hasTaskConstraint =
        normalizedQuery.isNotEmpty ||
        filter.status != null ||
        filter.overdueOnly;

    final nodeById = {for (final n in graph.nodes) n.id: n};
    final visibleIds = <String>{};

    if (!hasTaskConstraint) {
      for (final node in graph.nodes) {
        if (!filter.showMembers && node.kind == GraphNodeKind.member) {
          continue;
        }
        visibleIds.add(node.id);
      }
    } else {
      for (final node in graph.nodes) {
        if (node.kind == GraphNodeKind.task) {
          if (filter.status != null && node.status != filter.status) continue;
          if (filter.overdueOnly && !node.overdue) continue;
          if (normalizedQuery.isNotEmpty &&
              !_matchesQuery(node, normalizedQuery)) {
            continue;
          }
          visibleIds.add(node.id);
        } else if (normalizedQuery.isNotEmpty &&
            filter.status == null &&
            !filter.overdueOnly &&
            _matchesQuery(node, normalizedQuery)) {
          if (filter.showMembers || node.kind != GraphNodeKind.member) {
            visibleIds.add(node.id);
          }
        }
      }

      // Expand one hop from matched nodes so relationships stay intelligible.
      final seedIds = Set<String>.from(visibleIds);
      for (final edge in graph.edges) {
        if (seedIds.contains(edge.source) || seedIds.contains(edge.target)) {
          final sourceNode = nodeById[edge.source];
          final targetNode = nodeById[edge.target];
          if (sourceNode != null &&
              (filter.showMembers || sourceNode.kind != GraphNodeKind.member)) {
            visibleIds.add(sourceNode.id);
          }
          if (targetNode != null &&
              (filter.showMembers || targetNode.kind != GraphNodeKind.member)) {
            visibleIds.add(targetNode.id);
          }
        }
      }
    }

    final filteredNodes = graph.nodes
        .where((node) => visibleIds.contains(node.id))
        .toList(growable: false);
    final filteredEdges = graph.edges
        .where(
          (edge) =>
              visibleIds.contains(edge.source) &&
              visibleIds.contains(edge.target),
        )
        .toList(growable: false);

    return WorkspaceGraph(
      workspaceId: graph.workspaceId,
      workspaceName: graph.workspaceName,
      nodes: filteredNodes,
      edges: filteredEdges,
      stats: WorkspaceGraphStats(
        totalTopics: filteredNodes
            .where((n) => n.kind == GraphNodeKind.topic)
            .length,
        totalTasks: filteredNodes
            .where((n) => n.kind == GraphNodeKind.task)
            .length,
        totalMembers: filteredNodes
            .where((n) => n.kind == GraphNodeKind.member)
            .length,
        totalEdges: filteredEdges.length,
        overdueTasks: filteredNodes
            .where((n) => n.kind == GraphNodeKind.task && n.overdue)
            .length,
        completedTasks: filteredNodes
            .where(
              (n) =>
                  n.kind == GraphNodeKind.task &&
                  n.status == GraphTaskStatus.done,
            )
            .length,
      ),
    );
  }

  /// Computes a clean 3-column left-to-right layered DAG layout with
  /// barycenter ordering to minimize edge crossings.
  static GraphLayoutResult layout(WorkspaceGraph graph) {
    if (graph.nodes.isEmpty) {
      return const GraphLayoutResult(
        nodes: [],
        edges: [],
        canvasWidth: 0,
        canvasHeight: 0,
        neighborhoods: {},
      );
    }

    final topics = graph.nodes
        .where((n) => n.kind == GraphNodeKind.topic)
        .toList(growable: false);
    final tasks = graph.nodes
        .where((n) => n.kind == GraphNodeKind.task)
        .toList(growable: false);
    final members = graph.nodes
        .where((n) => n.kind == GraphNodeKind.member)
        .toList(growable: false);

    final topicOrder = <String, int>{
      for (var i = 0; i < topics.length; i++) topics[i].entityId: i,
    };

    // Group tasks by topic order to eliminate CONTAINS edge crossings.
    final sortedTasks = [...tasks]
      ..sort((a, b) {
        final orderA = topicOrder[a.topicId] ?? topics.length;
        final orderB = topicOrder[b.topicId] ?? topics.length;
        if (orderA != orderB) return orderA.compareTo(orderB);
        return a.label.compareTo(b.label);
      });

    final hasTopics = topics.isNotEmpty;
    final hasTasks = sortedTasks.isNotEmpty;

    final topicX = canvasPadding;
    final taskX = hasTopics ? topicX + topicWidth + columnGap : canvasPadding;
    final memberX = hasTasks
        ? taskX + taskWidth + columnGap
        : (hasTopics ? topicX + topicWidth + columnGap : canvasPadding);

    final positionedById = <String, PositionedGraphNode>{};

    // Place tasks first so topics can center on their task groups and
    // members can align to task barycenters.
    var taskCursorY = canvasPadding;
    final tasksByTopic = <String, List<PositionedGraphNode>>{};
    for (final task in sortedTasks) {
      final placed = PositionedGraphNode(
        node: task,
        x: taskX,
        y: taskCursorY,
        width: taskWidth,
        height: taskHeight,
      );
      positionedById[task.id] = placed;
      tasksByTopic.putIfAbsent(task.topicId ?? '', () => []).add(placed);
      taskCursorY += taskHeight + rowGap;
    }

    // Place topics centered around their child tasks while preventing overlap.
    var topicCursorY = canvasPadding;
    for (final topic in topics) {
      final children = tasksByTopic[topic.entityId];
      double desiredY = topicCursorY;
      if (children != null && children.isNotEmpty) {
        final groupTop = children.first.y;
        final groupBottom = children.last.bottom;
        desiredY = (groupTop + groupBottom) / 2 - topicHeight / 2;
      }
      final y = math.max(topicCursorY, desiredY);
      positionedById[topic.id] = PositionedGraphNode(
        node: topic,
        x: topicX,
        y: y,
        width: topicWidth,
        height: topicHeight,
      );
      topicCursorY = y + topicHeight + rowGap;
    }

    // Compute barycenter Y for each member from connected tasks.
    final memberTaskYs = <String, List<double>>{};
    for (final edge in graph.edges) {
      if (edge.kind == GraphEdgeKind.assignedTo ||
          edge.kind == GraphEdgeKind.mentions) {
        final taskNode = positionedById[edge.source];
        if (taskNode != null) {
          memberTaskYs.putIfAbsent(edge.target, () => []).add(taskNode.centerY);
        }
      }
    }

    double barycenterOf(WorkspaceGraphNode member) {
      final ys = memberTaskYs[member.id];
      if (ys == null || ys.isEmpty) return double.infinity;
      return ys.reduce((a, b) => a + b) / ys.length;
    }

    final sortedMembers = [...members]
      ..sort((a, b) {
        final cmp = barycenterOf(a).compareTo(barycenterOf(b));
        if (cmp != 0) return cmp;
        return a.label.compareTo(b.label);
      });

    var memberCursorY = canvasPadding;
    for (final member in sortedMembers) {
      final bc = barycenterOf(member);
      final desiredY = bc.isFinite ? bc - memberHeight / 2 : memberCursorY;
      final y = math.max(memberCursorY, desiredY);
      positionedById[member.id] = PositionedGraphNode(
        node: member,
        x: memberX,
        y: y,
        width: memberWidth,
        height: memberHeight,
      );
      memberCursorY = y + memberHeight + rowGap;
    }

    final positionedNodes = positionedById.values.toList(growable: false);

    // Route cubic Bezier curves horizontally between column ports.
    final routedEdges = <RoutedGraphEdge>[];
    for (final edge in graph.edges) {
      final source = positionedById[edge.source];
      final target = positionedById[edge.target];
      if (source == null || target == null) continue;

      final start = GraphPoint(source.right, source.centerY);
      final end = GraphPoint(target.x, target.centerY);
      final dx = (end.x - start.x).abs();
      final handleOffset = math.max(48.0, dx * 0.45);
      routedEdges.add(
        RoutedGraphEdge(
          edge: edge,
          start: start,
          control1: GraphPoint(start.x + handleOffset, start.y),
          control2: GraphPoint(end.x - handleOffset, end.y),
          end: end,
        ),
      );
    }

    // Build 1-hop neighborhood map for instant hover/selection highlighting.
    final neighborhoods = <String, GraphNeighborhood>{};
    for (final node in positionedNodes) {
      neighborhoods[node.node.id] = GraphNeighborhood(
        nodeIds: {node.node.id},
        edgeIds: <String>{},
      );
    }
    for (final edge in graph.edges) {
      final src = neighborhoods[edge.source];
      final dst = neighborhoods[edge.target];
      if (src == null || dst == null) continue;
      src.nodeIds.add(edge.target);
      src.edgeIds.add(edge.id);
      dst.nodeIds.add(edge.source);
      dst.edgeIds.add(edge.id);
    }

    final maxRight = positionedNodes.fold<double>(
      0,
      (prev, n) => math.max(prev, n.right),
    );
    final maxBottom = positionedNodes.fold<double>(
      0,
      (prev, n) => math.max(prev, n.bottom),
    );

    return GraphLayoutResult(
      nodes: positionedNodes,
      edges: routedEdges,
      canvasWidth: maxRight + canvasPadding,
      canvasHeight: maxBottom + canvasPadding,
      neighborhoods: neighborhoods,
    );
  }

  static bool _matchesQuery(WorkspaceGraphNode node, String query) {
    if (node.label.toLowerCase().contains(query)) return true;
    final sub = node.subtitle;
    if (sub != null && sub.toLowerCase().contains(query)) return true;
    return false;
  }
}
