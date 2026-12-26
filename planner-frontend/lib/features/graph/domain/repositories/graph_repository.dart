import '../../../../core/error/result.dart';
import '../entities/workspace_graph.dart';

abstract interface class GraphRepository {
  Future<Result<WorkspaceGraph>> getWorkspaceGraph(String workspaceId);
}
