import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../../tasks/data/mappers/task_mapper.dart';
import '../../../tasks/domain/entities/planner_task.dart';
import '../../domain/entities/task_update.dart';
import '../../domain/repositories/task_update_repository.dart';
import '../dtos/task_update_dto.dart';

final class TaskUpdateRepositoryImpl implements TaskUpdateRepository {
  const TaskUpdateRepositoryImpl(this._api);

  final ApiClient _api;
  @override
  Future<Result<PlannerTask>> workflow(
    PlannerTask task,
    String action,
    String summary, {
    String? target,
    int? progress,
  }) => _guard(() async {
    final raw = await _api.post<Object?>(
      ApiPaths.taskWorkflow(task.workspaceId, task.id),
      data: <String, Object?>{
        'action': action,
        'summary': summary,
        'target': ?target,
        'progress': ?progress,
        'expectedVersion': task.version,
      },
    );
    return TaskMapper.fromJson(_expectObject(raw));
  });

  Future<Result<T>> _guard<T>(Future<T> Function() fn) async {
    try {
      return Success(await fn());
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  Map<String, Object?> _expectObject(Object? raw) {
    if (raw is! Map) {
      throw const FormatException(AppStrings.taskReviewsExpectedJsonObject);
    }
    return Map<String, Object?>.from(raw);
  }

  @override
  Future<Result<PlannerTask>> startTask({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String summary,
  }) => _guard(() async {
    final raw = await _api.post<Object?>(
      ApiPaths.startTask(workspaceId, taskId),
      data: <String, Object?>{
        'expectedVersion': expectedVersion,
        'summary': summary.trim(),
      },
    );
    return TaskMapper.fromJson(_expectObject(raw));
  });

  @override
  Future<Result<PlannerTask>> recordProgress({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required int progress,
    required String summary,
  }) => _guard(() async {
    final raw = await _api.post<Object?>(
      ApiPaths.taskUpdates(workspaceId, taskId),
      data: <String, Object?>{
        'expectedVersion': expectedVersion,
        'progress': progress,
        'summary': summary.trim(),
      },
    );
    return TaskMapper.fromJson(_expectObject(raw));
  });

  @override
  Future<Result<PlannerTask>> reopenTask({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required int progress,
    required String summary,
  }) => _guard(() async {
    final raw = await _api.post<Object?>(
      ApiPaths.reopenTask(workspaceId, taskId),
      data: <String, Object?>{
        'expectedVersion': expectedVersion,
        'progress': progress,
        'summary': summary.trim(),
      },
    );
    return TaskMapper.fromJson(_expectObject(raw));
  });

  @override
  Future<Result<PageResult<TaskUpdate>>> listUpdates({
    required String workspaceId,
    required String taskId,
    String? cursor,
    int limit = 50,
  }) => _guard(() async {
    final raw = await _api.get<Object?>(
      ApiPaths.taskUpdates(workspaceId, taskId),
      queryParameters: <String, Object?>{
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final map = _expectObject(raw);
    final items = map['items'];
    if (items is! List) {
      throw const FormatException(
        AppStrings.taskUpdatesExpectedUpdatesItemsList,
      );
    }
    return PageResult<TaskUpdate>(
      items: items
          .whereType<Map>()
          .map((e) => TaskUpdateDto.fromJson(Map<String, Object?>.from(e)))
          .toList(growable: false),
      nextCursor: map['nextCursor'] as String?,
    );
  });

  @override
  Future<Result<TaskUpdate>> getUpdate({
    required String workspaceId,
    required String taskId,
    required String updateId,
  }) => _guard(() async {
    final raw = await _api.get<Object?>(
      ApiPaths.taskUpdate(workspaceId, taskId, updateId),
    );
    return TaskUpdateDto.fromJson(_expectObject(raw));
  });
}
