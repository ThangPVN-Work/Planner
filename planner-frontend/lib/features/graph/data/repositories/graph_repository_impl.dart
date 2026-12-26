import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:dio/dio.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../domain/entities/workspace_graph.dart';
import '../../domain/repositories/graph_repository.dart';
import '../data_sources/graph_remote_data_source.dart';

final class GraphRepositoryImpl implements GraphRepository {
  const GraphRepositoryImpl(this._remote);

  final GraphRemoteDataSource _remote;

  @override
  Future<Result<WorkspaceGraph>> getWorkspaceGraph(String workspaceId) async {
    try {
      return Success(await _remote.getWorkspaceGraph(workspaceId));
    } on DioException catch (error) {
      return Failed(ApiErrorMapper.fromDio(error));
    } catch (error) {
      return Failed(Failure(FailureCodes.unknownError, error.toString()));
    }
  }
}
