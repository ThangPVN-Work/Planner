import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../../tasks/data/mappers/task_mapper.dart';
import '../../../tasks/domain/entities/planner_task.dart';
import '../../domain/entities/evidence.dart';
import '../../domain/entities/submission_snapshot.dart';
import '../../domain/repositories/task_review_repository.dart';
import '../dtos/evidence_dto.dart';

final class TaskReviewRepositoryImpl implements TaskReviewRepository {
  const TaskReviewRepositoryImpl(this._api);

  final ApiClient _api;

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
  Future<Result<PlannerTask>> submitTask({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String summary,
    required List<Evidence> evidence,
  }) => _guard(() async {
    final raw = await _api.post<Object?>(
      ApiPaths.taskSubmissions(workspaceId, taskId),
      data: <String, Object?>{
        'expectedVersion': expectedVersion,
        'summary': summary.trim(),
        'evidence': evidence.map(EvidenceDto.toJson).toList(growable: false),
      },
    );
    return TaskMapper.fromJson(_expectObject(raw));
  });

  @override
  Future<Result<PlannerTask>> reviewSubmission({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String updateId,
    required ReviewVerdict verdict,
    required String comment,
    int? progress,
  }) => _guard(() async {
    final raw = await _api.post<Object?>(
      ApiPaths.taskReviews(workspaceId, taskId),
      data: <String, Object?>{
        'expectedVersion': expectedVersion,
        'updateId': updateId,
        'verdict': verdict.apiValue,
        'comment': comment.trim(),
        'progress': ?progress,
      },
    );
    return TaskMapper.fromJson(_expectObject(raw));
  });

  @override
  Future<Result<PageResult<TaskReview>>> listReviews({
    required String workspaceId,
    required String taskId,
    String? updateId,
    String? cursor,
    int limit = 50,
  }) => _guard(() async {
    final raw = await _api.get<Object?>(
      ApiPaths.taskReviews(workspaceId, taskId),
      queryParameters: <String, Object?>{
        'limit': limit,
        if (updateId != null && updateId.isNotEmpty) 'updateId': updateId,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final map = _expectObject(raw);
    final items = map['items'];
    if (items is! List) {
      throw const FormatException(
        AppStrings.taskReviewsExpectedReviewsItemsList,
      );
    }
    return PageResult<TaskReview>(
      items: items
          .whereType<Map>()
          .map((e) => EvidenceDto.parseReview(Map<String, Object?>.from(e)))
          .toList(growable: false),
      nextCursor: map['nextCursor'] as String?,
    );
  });
}
