import '../../domain/entities/workspace_graph.dart';

abstract final class WorkspaceGraphMapper {
  static WorkspaceGraph fromJson(Map<String, Object?> json) {
    final rawNodes = json['nodes'];
    final rawEdges = json['edges'];
    final rawStats = json['stats'];

    final nodes = rawNodes is List
        ? rawNodes
              .whereType<Map>()
              .map((item) => _nodeFromJson(Map<String, Object?>.from(item)))
              .toList(growable: false)
        : const <WorkspaceGraphNode>[];

    final edges = rawEdges is List
        ? rawEdges
              .whereType<Map>()
              .map((item) => _edgeFromJson(Map<String, Object?>.from(item)))
              .toList(growable: false)
        : const <WorkspaceGraphEdge>[];

    final statsMap = rawStats is Map
        ? Map<String, Object?>.from(rawStats)
        : const <String, Object?>{};

    return WorkspaceGraph(
      workspaceId: (json['workspaceId'] as String?) ?? '',
      workspaceName: (json['workspaceName'] as String?) ?? '',
      nodes: nodes,
      edges: edges,
      stats: WorkspaceGraphStats(
        totalTopics: (statsMap['totalTopics'] as num?)?.toInt() ?? 0,
        totalTasks: (statsMap['totalTasks'] as num?)?.toInt() ?? 0,
        totalMembers: (statsMap['totalMembers'] as num?)?.toInt() ?? 0,
        totalEdges: (statsMap['totalEdges'] as num?)?.toInt() ?? 0,
        overdueTasks: (statsMap['overdueTasks'] as num?)?.toInt() ?? 0,
        completedTasks: (statsMap['completedTasks'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  static WorkspaceGraphNode _nodeFromJson(Map<String, Object?> json) {
    final kind = switch (json['kind'] as String?) {
      'TOPIC' => GraphNodeKind.topic,
      'MEMBER' => GraphNodeKind.member,
      _ => GraphNodeKind.task,
    };

    final status = switch (json['status'] as String?) {
      'TODO' => GraphTaskStatus.todo,
      'IN_PROGRESS' => GraphTaskStatus.inProgress,
      'IN_REVIEW' => GraphTaskStatus.inReview,
      'DONE' => GraphTaskStatus.done,
      _ => null,
    };

    final dueAtRaw = json['dueAt'] as String?;

    return WorkspaceGraphNode(
      id: (json['id'] as String?) ?? '',
      entityId: (json['entityId'] as String?) ?? '',
      kind: kind,
      label: (json['label'] as String?) ?? '',
      subtitle: json['subtitle'] as String?,
      status: status,
      progress: (json['progress'] as num?)?.toInt(),
      dueAt: dueAtRaw != null ? DateTime.tryParse(dueAtRaw) : null,
      overdue: (json['overdue'] as bool?) ?? false,
      taskCount: (json['taskCount'] as num?)?.toInt(),
      topicId: json['topicId'] as String?,
    );
  }

  static WorkspaceGraphEdge _edgeFromJson(Map<String, Object?> json) {
    final kind = switch (json['kind'] as String?) {
      'CONTAINS' => GraphEdgeKind.contains,
      'MENTIONS' => GraphEdgeKind.mentions,
      _ => GraphEdgeKind.assignedTo,
    };

    return WorkspaceGraphEdge(
      id: (json['id'] as String?) ?? '',
      source: (json['source'] as String?) ?? '',
      target: (json['target'] as String?) ?? '',
      kind: kind,
    );
  }
}
