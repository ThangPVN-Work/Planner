import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../domain/entities/topic.dart';
import '../../../workspaces/domain/entities/workspace.dart';
import 'topic_view_model.dart';

final topicSettingsViewModelProvider = Provider(TopicSettingsViewModel.new);

class TopicSettingsViewModel {
  TopicSettingsViewModel(this.ref);
  final Ref ref;
  Future<({Topic? topic, String? error})> save({
    required Workspace workspace,
    String? topicId,
    required String title,
    required String description,
    required String color,
    required List<String> labels,
  }) async {
    final actor = ref.read(sessionProvider).session?.id;
    final repo = ref.read(topicRepositoryProvider);
    final result = topicId == null
        ? await repo.createTopic(
            workspaceId: workspace.id,
            title: title,
            description: description,
            color: color,
          )
        : await repo.updateTopic(
            workspaceId: workspace.id,
            topicId: topicId,
            title: title,
            description: description,
            color: color,
            expectedWorkspaceVersion: workspace.version,
          );
    if (result.isFailed) {
      return (topic: null, error: result.failureOrNull!.message);
    }
    if (!ref.mounted || actor != ref.read(sessionProvider).session?.id) {
      return (topic: null, error: AppStrings.topicsPhienDangNhapDaThayDoi);
    }
    String? error;
    final latest = await ref
        .read(workspaceRepositoryProvider)
        .getWorkspace(workspace.id);
    if (latest.isFailed) {
      error = latest.failureOrNull!.message;
    } else if (ref.read(sessionProvider).session?.ownsWorkspace(workspace.id) ??
        false) {
      final saved = await ref
          .read(workspaceRepositoryProvider)
          .updateWorkspace(
            workspaceId: workspace.id,
            name: latest.valueOrNull!.name,
            expectedVersion: latest.valueOrNull!.version,
            labels: labels,
          );
      error = saved.failureOrNull?.message;
    }
    if (ref.mounted) {
      ref.invalidate(workspaceTopicsProvider(workspace.id));
      ref.invalidate(activeWorkspaceProvider(workspace.id));
    }
    return (topic: result.valueOrNull, error: error);
  }
}
