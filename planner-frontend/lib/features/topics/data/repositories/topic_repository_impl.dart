import 'package:planner_frontend/core/network/api_paths.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../../../core/error/result.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../../domain/entities/topic.dart';
import '../../domain/repositories/topic_repository.dart';

final class TopicRemoteDataSource {
  const TopicRemoteDataSource(this._api);

  final ApiClient _api;

  Topic _parseTopic(Map<String, Object?> json) {
    final id = json['id'];
    final workspaceId = json['workspaceId'];
    final title = json['title'];
    final position = json['position'];
    if (id is! String ||
        workspaceId is! String ||
        title is! String ||
        position is! String) {
      throw const FormatException(AppStrings.topicsInvalidTopicPayload);
    }
    final updatedRaw = json['updatedAt'];
    return Topic(
      id: id,
      workspaceId: workspaceId,
      title: title,
      description: json['description'] as String? ?? '',
      color: json['color'] as String? ?? 'teal',
      position: position,
      creatorId: json['creator'] as String?,
      updatedAt: updatedRaw is String
          ? DateTime.parse(updatedRaw).toUtc()
          : null,
    );
  }

  Future<PageResult<Topic>> listTopics({
    required String workspaceId,
    String? cursor,
    int limit = 100,
  }) async {
    final raw = await _api.get<Object?>(
      ApiPaths.topics(workspaceId),
      queryParameters: <String, Object?>{
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    if (raw is! Map) {
      throw const FormatException(AppStrings.topicsInvalidTopicsPage);
    }
    final map = Map<String, Object?>.from(raw);
    final items = map['items'];
    if (items is! List) {
      throw const FormatException(AppStrings.topicsInvalidTopicsItems);
    }
    return PageResult<Topic>(
      items: items
          .whereType<Map>()
          .map((item) => _parseTopic(Map<String, Object?>.from(item)))
          .toList(growable: false),
      nextCursor: map['nextCursor'] as String?,
    );
  }

  Future<Topic> createTopic({
    required String workspaceId,
    required String title,
    String description = '',
    String color = 'teal',
  }) async {
    final raw = await _api.post<Object?>(
      ApiPaths.topics(workspaceId),
      data: <String, Object?>{
        'title': title.trim(),
        'description': description,
        'color': color,
      },
    );
    if (raw is! Map) {
      throw const FormatException(AppStrings.topicsInvalidTopicResponse);
    }
    return _parseTopic(Map<String, Object?>.from(raw));
  }

  Future<Topic> updateTopic({
    required String workspaceId,
    required String topicId,
    required String title,
    String description = '',
    String color = 'teal',
    required int expectedWorkspaceVersion,
  }) async {
    final raw = await _api.patch<Object?>(
      ApiPaths.topic(workspaceId, topicId),
      data: <String, Object?>{
        'title': title.trim(),
        'description': description,
        'color': color,
        'expectedWorkspaceVersion': expectedWorkspaceVersion,
      },
    );
    if (raw is! Map) {
      throw const FormatException(AppStrings.topicsInvalidTopicResponse);
    }
    return _parseTopic(Map<String, Object?>.from(raw));
  }
}

final class TopicRepositoryImpl implements TopicRepository {
  const TopicRepositoryImpl(this._remote);

  final TopicRemoteDataSource _remote;

  Future<Result<T>> _guard<T>(Future<T> Function() fn) async {
    try {
      return Success(await fn());
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<PageResult<Topic>>> listTopics({
    required String workspaceId,
    String? cursor,
    int limit = 100,
  }) => _guard(
    () => _remote.listTopics(
      workspaceId: workspaceId,
      cursor: cursor,
      limit: limit,
    ),
  );

  @override
  Future<Result<Topic>> createTopic({
    required String workspaceId,
    required String title,
    String description = '',
    String color = 'teal',
  }) => _guard(
    () => _remote.createTopic(
      workspaceId: workspaceId,
      title: title,
      description: description,
      color: color,
    ),
  );

  @override
  Future<Result<Topic>> updateTopic({
    required String workspaceId,
    required String topicId,
    required String title,
    String description = '',
    String color = 'teal',
    required int expectedWorkspaceVersion,
  }) => _guard(
    () => _remote.updateTopic(
      workspaceId: workspaceId,
      topicId: topicId,
      title: title,
      description: description,
      color: color,
      expectedWorkspaceVersion: expectedWorkspaceVersion,
    ),
  );
}
