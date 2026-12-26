import 'package:flutter_test/flutter_test.dart';
import 'package:planner_frontend/features/graph/domain/entities/workspace_graph.dart';
import 'package:planner_frontend/features/graph/domain/services/graph_layout_engine.dart';

void main() {
  WorkspaceGraph buildSampleGraph() {
    return const WorkspaceGraph(
      workspaceId: 'ws-1',
      workspaceName: 'Acme Corp Dev',
      nodes: [
        WorkspaceGraphNode(
          id: 'topic:t1',
          entityId: 't1',
          kind: GraphNodeKind.topic,
          label: 'Backend API',
          progress: 50,
          taskCount: 2,
        ),
        WorkspaceGraphNode(
          id: 'topic:t2',
          entityId: 't2',
          kind: GraphNodeKind.topic,
          label: 'Frontend UI',
          progress: 100,
          taskCount: 1,
        ),
        WorkspaceGraphNode(
          id: 'task:k1',
          entityId: 'k1',
          kind: GraphNodeKind.task,
          label: 'Design Graph Endpoint',
          subtitle: 'TASK-1',
          status: GraphTaskStatus.inProgress,
          progress: 60,
          overdue: true,
          topicId: 't1',
        ),
        WorkspaceGraphNode(
          id: 'task:k2',
          entityId: 'k2',
          kind: GraphNodeKind.task,
          label: 'Write Migration',
          subtitle: 'TASK-2',
          status: GraphTaskStatus.todo,
          progress: 20,
          topicId: 't1',
        ),
        WorkspaceGraphNode(
          id: 'task:k3',
          entityId: 'k3',
          kind: GraphNodeKind.task,
          label: 'Build Canvas View',
          subtitle: 'TASK-3',
          status: GraphTaskStatus.done,
          progress: 100,
          topicId: 't2',
        ),
        WorkspaceGraphNode(
          id: 'member:m1',
          entityId: 'm1',
          kind: GraphNodeKind.member,
          label: 'Alice',
          taskCount: 1,
        ),
        WorkspaceGraphNode(
          id: 'member:m2',
          entityId: 'm2',
          kind: GraphNodeKind.member,
          label: 'Bob',
          taskCount: 2,
        ),
      ],
      edges: [
        WorkspaceGraphEdge(
          id: 'e1',
          source: 'topic:t1',
          target: 'task:k1',
          kind: GraphEdgeKind.contains,
        ),
        WorkspaceGraphEdge(
          id: 'e2',
          source: 'topic:t1',
          target: 'task:k2',
          kind: GraphEdgeKind.contains,
        ),
        WorkspaceGraphEdge(
          id: 'e3',
          source: 'topic:t2',
          target: 'task:k3',
          kind: GraphEdgeKind.contains,
        ),
        WorkspaceGraphEdge(
          id: 'e4',
          source: 'task:k1',
          target: 'member:m2',
          kind: GraphEdgeKind.assignedTo,
        ),
        WorkspaceGraphEdge(
          id: 'e5',
          source: 'task:k3',
          target: 'member:m1',
          kind: GraphEdgeKind.assignedTo,
        ),
        WorkspaceGraphEdge(
          id: 'e6',
          source: 'task:k2',
          target: 'member:m2',
          kind: GraphEdgeKind.mentions,
        ),
      ],
      stats: WorkspaceGraphStats(
        totalTopics: 2,
        totalTasks: 3,
        totalMembers: 2,
        totalEdges: 6,
        overdueTasks: 1,
        completedTasks: 1,
      ),
    );
  }

  test('places topics, tasks, and members in 3 non-overlapping columns', () {
    final layout = GraphLayoutEngine.layout(buildSampleGraph());

    expect(layout.nodes.length, 7);
    expect(layout.edges.length, 6);

    final topics = layout.nodes
        .where((n) => n.node.kind == GraphNodeKind.topic)
        .toList();
    final tasks = layout.nodes
        .where((n) => n.node.kind == GraphNodeKind.task)
        .toList();
    final members = layout.nodes
        .where((n) => n.node.kind == GraphNodeKind.member)
        .toList();

    expect(topics.first.x < tasks.first.x, isTrue);
    expect(tasks.first.x < members.first.x, isTrue);

    // Ensure no two nodes in the same column overlap vertically.
    for (final column in [topics, tasks, members]) {
      column.sort((a, b) => a.y.compareTo(b.y));
      for (var i = 1; i < column.length; i++) {
        expect(column[i].y >= column[i - 1].bottom, isTrue);
      }
    }

    // Bob (connected to k1, k2) should be placed above Alice (connected to k3).
    final bob = members.firstWhere((m) => m.node.id == 'member:m2');
    final alice = members.firstWhere((m) => m.node.id == 'member:m1');
    expect(bob.y < alice.y, isTrue);
  });

  test('computes 1-hop neighborhoods for hover and selection highlight', () {
    final layout = GraphLayoutEngine.layout(buildSampleGraph());
    final k1Hood = layout.neighborhoods['task:k1']!;

    expect(k1Hood.nodeIds, {'task:k1', 'topic:t1', 'member:m2'});
    expect(k1Hood.edgeIds, {'e1', 'e4'});
  });

  test('filters by status and hides members when showMembers is false', () {
    final filtered = GraphLayoutEngine.filterGraph(
      buildSampleGraph(),
      const GraphFilter(status: GraphTaskStatus.done, showMembers: false),
    );

    expect(filtered.nodes.map((n) => n.id).toSet(), {'topic:t2', 'task:k3'});
    expect(filtered.edges.map((e) => e.id).toList(), ['e3']);
  });
}
