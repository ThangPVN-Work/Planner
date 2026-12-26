import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planner_frontend/app/di/repository_providers.dart';
import 'package:planner_frontend/core/error/failure.dart';
import 'package:planner_frontend/core/error/result.dart';
import 'package:planner_frontend/features/graph/domain/entities/workspace_graph.dart';
import 'package:planner_frontend/features/graph/domain/repositories/graph_repository.dart';
import 'package:planner_frontend/features/graph/presentation/views/workspace_graph_view.dart';
import 'package:planner_frontend/features/graph/presentation/widgets/graph_inspector_panel.dart';
import 'package:planner_frontend/features/graph/presentation/widgets/graph_state_views.dart';

final class _StubGraphRepository implements GraphRepository {
  _StubGraphRepository(this._handler);

  final Future<Result<WorkspaceGraph>> Function(String workspaceId) _handler;

  @override
  Future<Result<WorkspaceGraph>> getWorkspaceGraph(String workspaceId) =>
      _handler(workspaceId);
}

void main() {
  Widget buildSubject(GraphRepository repo) {
    return ProviderScope(
      overrides: [graphRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1280,
            height: 800,
            child: WorkspaceGraphView(workspaceId: 'ws-1'),
          ),
        ),
      ),
    );
  }

  testWidgets('renders loading skeleton while graph is fetching', (
    tester,
  ) async {
    final completer = Completer<Result<WorkspaceGraph>>();
    await tester.pumpWidget(
      buildSubject(_StubGraphRepository((_) => completer.future)),
    );
    await tester.pump();

    expect(find.byType(GraphSkeletonView), findsOneWidget);
  });

  testWidgets('renders empty state when workspace has no nodes', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSubject(
        _StubGraphRepository(
          (_) async => const Success(
            WorkspaceGraph(
              workspaceId: 'ws-1',
              workspaceName: 'Empty Space',
              nodes: [],
              edges: [],
              stats: WorkspaceGraphStats(
                totalTopics: 0,
                totalTasks: 0,
                totalMembers: 0,
                totalEdges: 0,
                overdueTasks: 0,
                completedTasks: 0,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GraphEmptyView), findsOneWidget);
    expect(find.text('Tạo công việc đầu tiên'), findsOneWidget);
  });

  testWidgets('renders error state and retries on button tap', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      buildSubject(
        _StubGraphRepository((_) async {
          attempts += 1;
          if (attempts == 1) {
            return const Failed(Failure('NETWORK_ERROR', 'Mất kết nối'));
          }
          return const Success(
            WorkspaceGraph(
              workspaceId: 'ws-1',
              workspaceName: 'Recovered Space',
              nodes: [
                WorkspaceGraphNode(
                  id: 'topic:t1',
                  entityId: 't1',
                  kind: GraphNodeKind.topic,
                  label: 'Core API',
                  progress: 40,
                  taskCount: 1,
                ),
              ],
              edges: [],
              stats: WorkspaceGraphStats(
                totalTopics: 1,
                totalTasks: 0,
                totalMembers: 0,
                totalEdges: 0,
                overdueTasks: 0,
                completedTasks: 0,
              ),
            ),
          );
        }),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GraphErrorView), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Core API'), findsOneWidget);
  });

  testWidgets('selects node to open inspector and closes on Escape', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSubject(
        _StubGraphRepository(
          (_) async => const Success(
            WorkspaceGraph(
              workspaceId: 'ws-1',
              workspaceName: 'Acme Corp',
              nodes: [
                WorkspaceGraphNode(
                  id: 'topic:t1',
                  entityId: 't1',
                  kind: GraphNodeKind.topic,
                  label: 'Sprint 14',
                  progress: 50,
                  taskCount: 1,
                ),
                WorkspaceGraphNode(
                  id: 'task:k1',
                  entityId: 'k1',
                  kind: GraphNodeKind.task,
                  label: 'Implement Graph UI',
                  subtitle: 'TASK-14',
                  status: GraphTaskStatus.inProgress,
                  progress: 50,
                  topicId: 't1',
                ),
              ],
              edges: [
                WorkspaceGraphEdge(
                  id: 'e1',
                  source: 'topic:t1',
                  target: 'task:k1',
                  kind: GraphEdgeKind.contains,
                ),
              ],
              stats: WorkspaceGraphStats(
                totalTopics: 1,
                totalTasks: 1,
                totalMembers: 0,
                totalEdges: 1,
                overdueTasks: 0,
                completedTasks: 0,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fit view'), findsOneWidget);
    await tester.tap(find.text('Implement Graph UI'));
    await tester.pumpAndSettle();

    expect(find.byType(GraphInspectorPanel), findsOneWidget);
    expect(find.text('Mở chi tiết công việc'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byType(GraphInspectorPanel), findsNothing);
  });
}
