import 'package:planner_frontend/core/network/api_paths.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/task_import_job.dart';
import '../../domain/entities/task_notification.dart';
import '../../domain/repositories/task_tools_repository.dart';

class TaskToolsRepositoryImpl implements TaskToolsRepository {
  const TaskToolsRepositoryImpl(this.api);
  final ApiClient api;
  Future<Result<T>> guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } catch (e) {
      return Failed(ApiErrorMapper.fromUnknown(e));
    }
  }

  Map<String, Object?> map(Object? value) =>
      Map<String, Object?>.from(value as Map);
  Map<String, String> strings(Object? value) =>
      Map<String, String>.from(value as Map);
  TaskImportJob job(Object? value) {
    final m = map(value);
    return TaskImportJob(
      id: m['id'] as String,
      workspaceId: m['workspaceId'] as String,
      creator: m['creator'] as String,
      fileName: m['fileName'] as String,
      sheet: m['sheet'] as String,
      mapping: strings(m['mapping']),
      rows: (m['rows'] as List).map((v) {
        final r = map(v);
        return TaskImportRow(
          id: r['id'] as String,
          values: strings(r['values']),
          issue: r['issue'] as String?,
          failure: r['failure'] as String?,
          saved: r['saved'] == true,
        );
      }).toList(),
      version: (m['version'] as num).toInt(),
      createdAt: DateTime.parse(m['createdAt'] as String),
      updatedAt: DateTime.parse(m['updatedAt'] as String),
    );
  }

  @override
  Future<Result<List<TaskImportJob>>> importJobs(String workspace) => guard(
    () async =>
        ((await api.get<Object?>(ApiPaths.importJobs(workspace))) as List)
            .map(job)
            .toList(),
  );
  @override
  Future<Result<TaskImportJob>> saveImportJob(TaskImportJob value) => guard(
    () async => job(
      await api.put<Object?>(
        ApiPaths.importJob(value.workspaceId, value.id),
        data: {
          'fileName': value.fileName,
          'sheet': value.sheet,
          'mapping': value.mapping,
          'expectedVersion': value.version,
          'rows': [
            for (final r in value.rows)
              {
                'id': r.id,
                'values': r.values,
                'issue': ?r.issue,
                'failure': ?r.failure,
                'saved': r.saved,
              },
          ],
        },
      ),
    ),
  );
  @override
  Future<Result<List<TaskNotification>>> reviewHistory(String workspace) =>
      guard(
        () async =>
            ((await api.get<Object?>(
              ApiPaths.reviewHistory(workspace),
            )) as List).map((v) {
              final m = map(v);
              return TaskNotification(
                id: m['id'] as String,
                taskId: m['taskId'] as String,
                taskKey: m['key'] as String,
                title: m['title'] as String,
                actor: m['actor'] as String,
                type: m['type'] as String,
                summary: m['summary'] as String,
                createdAt: DateTime.parse(m['createdAt'] as String),
                read: m['read'] == true,
              );
            }).toList(),
      );
  @override
  Future<Result<List<TaskNotification>>> notifications(String workspace) =>
      guard(
        () async =>
            ((await api.get<Object?>(
              ApiPaths.notifications(workspace),
            )) as List).map((v) {
              final m = map(v);
              return TaskNotification(
                id: m['id'] as String,
                taskId: m['taskId'] as String,
                taskKey: m['key'] as String,
                title: m['title'] as String,
                actor: m['actor'] as String,
                type: m['type'] as String,
                summary: m['summary'] as String,
                createdAt: DateTime.parse(m['createdAt'] as String),
                read: m['read'] == true,
              );
            }).toList(),
      );
  @override
  Future<Result<void>> readNotifications(String workspace, {String? id}) =>
      guard(() async {
        await api.put<Object?>(
          ApiPaths.readNotifications(workspace),
          data: {'id': ?id},
        );
      });
}
