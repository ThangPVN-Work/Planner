enum GraphNodeKind { topic, task, member }

enum GraphEdgeKind { contains, assignedTo, mentions }

enum GraphTaskStatus { todo, inProgress, inReview, done }

final class WorkspaceGraphNode {
  const WorkspaceGraphNode({
    required this.id,
    required this.entityId,
    required this.kind,
    required this.label,
    this.subtitle,
    this.status,
    this.progress,
    this.dueAt,
    this.overdue = false,
    this.taskCount,
    this.topicId,
  });

  final String id;
  final String entityId;
  final GraphNodeKind kind;
  final String label;
  final String? subtitle;
  final GraphTaskStatus? status;
  final int? progress;
  final DateTime? dueAt;
  final bool overdue;
  final int? taskCount;
  final String? topicId;
}

final class WorkspaceGraphEdge {
  const WorkspaceGraphEdge({
    required this.id,
    required this.source,
    required this.target,
    required this.kind,
  });

  final String id;
  final String source;
  final String target;
  final GraphEdgeKind kind;
}

final class WorkspaceGraphStats {
  const WorkspaceGraphStats({
    required this.totalTopics,
    required this.totalTasks,
    required this.totalMembers,
    required this.totalEdges,
    required this.overdueTasks,
    required this.completedTasks,
  });

  final int totalTopics;
  final int totalTasks;
  final int totalMembers;
  final int totalEdges;
  final int overdueTasks;
  final int completedTasks;
}

final class WorkspaceGraph {
  const WorkspaceGraph({
    required this.workspaceId,
    required this.workspaceName,
    required this.nodes,
    required this.edges,
    required this.stats,
  });

  final String workspaceId;
  final String workspaceName;
  final List<WorkspaceGraphNode> nodes;
  final List<WorkspaceGraphEdge> edges;
  final WorkspaceGraphStats stats;

  bool get isEmpty => nodes.isEmpty;
}

final class GraphFilter {
  const GraphFilter({
    this.query = '',
    this.status,
    this.overdueOnly = false,
    this.showMembers = true,
  });

  final String query;
  final GraphTaskStatus? status;
  final bool overdueOnly;
  final bool showMembers;

  bool get hasActiveFilter =>
      query.trim().isNotEmpty || status != null || overdueOnly || !showMembers;

  GraphFilter copyWith({
    String? query,
    GraphTaskStatus? status,
    bool clearStatus = false,
    bool? overdueOnly,
    bool? showMembers,
  }) {
    return GraphFilter(
      query: query ?? this.query,
      status: clearStatus ? null : (status ?? this.status),
      overdueOnly: overdueOnly ?? this.overdueOnly,
      showMembers: showMembers ?? this.showMembers,
    );
  }
}
