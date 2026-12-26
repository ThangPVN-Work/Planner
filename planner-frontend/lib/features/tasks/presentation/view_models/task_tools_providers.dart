import '../../../../core/error/result.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../domain/entities/task_import_job.dart';
import '../../domain/entities/task_notification.dart';

final importJobsProvider = FutureProvider.autoDispose
    .family<List<TaskImportJob>, String>((ref, w) async {
      ref.watch(sessionProvider);
      final result = await ref.watch(taskToolsRepositoryProvider).importJobs(w);
      if (result.isFailed) throw result.failureOrNull!;
      return result.valueOrNull!;
    });
final notificationsProvider = FutureProvider.autoDispose
    .family<List<TaskNotification>, String>((ref, w) async {
      ref.watch(sessionProvider);
      final result = await ref
          .watch(taskToolsRepositoryProvider)
          .notifications(w);
      if (result.isFailed) throw result.failureOrNull!;
      return result.valueOrNull!;
    });
final reviewHistoryProvider = FutureProvider.autoDispose
    .family<List<TaskNotification>, String>((ref, w) async {
      ref.watch(sessionProvider);
      final result = await ref
          .watch(taskToolsRepositoryProvider)
          .reviewHistory(w);
      if (result.isFailed) throw result.failureOrNull!;
      return result.valueOrNull!;
    });
final taskNotificationViewModelProvider = Provider(
  TaskNotificationViewModel.new,
);

class TaskNotificationViewModel {
  TaskNotificationViewModel(this.ref);
  final Ref ref;
  Future<Result<void>> markRead(String workspace, {String? id}) async {
    final result = await ref
        .read(taskToolsRepositoryProvider)
        .readNotifications(workspace, id: id);
    if (ref.mounted && result.isSuccess) {
      ref.invalidate(notificationsProvider(workspace));
    }
    return result;
  }
}
