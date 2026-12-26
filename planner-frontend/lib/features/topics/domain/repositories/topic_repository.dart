import '../../../../core/error/result.dart';
import '../../../../shared/domain/models/page_result.dart';
import '../entities/topic.dart';

abstract interface class TopicRepository {
  Future<Result<PageResult<Topic>>> listTopics({
    required String workspaceId,
    String? cursor,
    int limit = 100,
  });

  Future<Result<Topic>> createTopic({
    required String workspaceId,
    required String title,
    String description = '',
    String color = 'teal',
  });

  Future<Result<Topic>> updateTopic({
    required String workspaceId,
    required String topicId,
    required String title,
    String description = '',
    String color = 'teal',
    required int expectedWorkspaceVersion,
  });
}
