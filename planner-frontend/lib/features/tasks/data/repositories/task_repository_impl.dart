import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../domain/entities/planner_task.dart';
import '../../domain/entities/task_filter.dart';
import '../../domain/repositories/task_repository.dart';
import '../dtos/task_filter_query.dart';
import '../mappers/task_mapper.dart';

final class TaskRemoteDataSource {
  const TaskRemoteDataSource(this._api);

  final ApiClient _api;

  Map<String, Object?> _expectObject(Object? raw) {
    if (raw is! Map) {
      throw const FormatException(AppStrings.tasksExpectedTaskJsonObject);
    }
    return Map<String, Object?>.from(raw);
  }

  Future<PageResult<PlannerTask>> listTasks({
    required String workspaceId,
    required TaskFilter filter,
  }) async {
    final raw = await _api.get<Object?>(
      ApiPaths.tasks(workspaceId),
      queryParameters: TaskRequestMapper.toQueryMap(filter),
    );
    final map = _expectObject(raw);
    final items = map['items'];
    if (items is! List) {
      throw const FormatException(AppStrings.tasksExpectedItemsListInTaskPage);
    }
    return PageResult<PlannerTask>(
      items: items
          .whereType<Map>()
          .map((item) => TaskMapper.fromJson(Map<String, Object?>.from(item)))
          .toList(growable: false),
      nextCursor: map['nextCursor'] as String?,
    );
  }

  Future<PlannerTask> getTask({
    required String workspaceId,
    required String taskId,
  }) async {
    final raw = await _api.get<Object?>(ApiPaths.task(workspaceId, taskId));
    return TaskMapper.fromJson(_expectObject(raw));
  }

  Future<PlannerTask> getTaskByKey({
    required String workspaceId,
    required String key,
  }) async {
    final normalizedKey = key.startsWith('#') ? key.substring(1) : key;
    final raw = await _api.get<Object?>(
      ApiPaths.taskByKey(workspaceId, normalizedKey),
    );
    return TaskMapper.fromJson(_expectObject(raw));
  }

  Future<PlannerTask> createTask(CreateTaskCommand command) async {
    final raw = await _api.post<Object?>(
      command.importBatch == null
          ? ApiPaths.tasks(command.workspaceId)
          : ApiPaths.importJobTasks(command.workspaceId, command.importBatch!),
      data: TaskRequestMapper.toCreateJson(command),
    );
    return TaskMapper.fromJson(_expectObject(raw));
  }

  Future<PlannerTask> editTask(EditTaskCommand command) async {
    final raw = await _api.patch<Object?>(
      ApiPaths.task(command.workspaceId, command.taskId),
      data: TaskRequestMapper.toEditJson(command),
    );
    return TaskMapper.fromJson(_expectObject(raw));
  }

  Future<PlannerTask> assignTask(AssignTaskCommand command) async {
    final raw = await _api.put<Object?>(
      ApiPaths.taskAssignees(command.workspaceId, command.taskId),
      data: TaskRequestMapper.toAssignJson(command),
    );
    return TaskMapper.fromJson(_expectObject(raw));
  }

  Future<PlannerTask> moveTask(MoveTaskCommand command) async {
    final raw = await _api.post<Object?>(
      ApiPaths.moveTask(command.workspaceId, command.taskId),
      data: TaskRequestMapper.toMoveJson(command),
    );
    return TaskMapper.fromJson(_expectObject(raw));
  }
}

final class TaskRepositoryImpl implements TaskRepository {
  const TaskRepositoryImpl(this._remote);

  final TaskRemoteDataSource _remote;

  Future<Result<T>> _guard<T>(Future<T> Function() fn) async {
    try {
      return Success(await fn());
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<PageResult<PlannerTask>>> listTasks({
    required String workspaceId,
    required TaskFilter filter,
  }) =>
      _guard(() => _remote.listTasks(workspaceId: workspaceId, filter: filter));

  @override
  Future<Result<PlannerTask>> getTask({
    required String workspaceId,
    required String taskId,
  }) => _guard(() => _remote.getTask(workspaceId: workspaceId, taskId: taskId));

  @override
  Future<Result<PlannerTask>> getTaskByKey({
    required String workspaceId,
    required String key,
  }) => _guard(() => _remote.getTaskByKey(workspaceId: workspaceId, key: key));

  @override
  Future<Result<PlannerTask>> createTask(CreateTaskCommand command) =>
      _guard(() => _remote.createTask(command));

  @override
  Future<Result<PlannerTask>> editTask(EditTaskCommand command) =>
      _guard(() => _remote.editTask(command));

  @override
  Future<Result<PlannerTask>> assignTask(AssignTaskCommand command) =>
      _guard(() => _remote.assignTask(command));

  @override
  Future<Result<PlannerTask>> moveTask(MoveTaskCommand command) =>
      _guard(() => _remote.moveTask(command));
}
