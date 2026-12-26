import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/workspace_graph.dart';
import '../mappers/workspace_graph_mapper.dart';

final class GraphRemoteDataSource {
  const GraphRemoteDataSource(this._api);

  final ApiClient _api;

  Future<WorkspaceGraph> getWorkspaceGraph(String workspaceId) async {
    final raw = await _api.get<Object?>(ApiPaths.workspaceGraph(workspaceId));
    if (raw is! Map) {
      throw const FormatException(
        AppStrings.graphExpectedWorkspacegraphJsonObject,
      );
    }
    return WorkspaceGraphMapper.fromJson(Map<String, Object?>.from(raw));
  }
}
