import '../../../../core/error/result.dart';
import '../entities/task_import_job.dart';
import '../entities/task_notification.dart';

abstract interface class TaskToolsRepository {
  Future<Result<List<TaskImportJob>>> importJobs(String workspace);
  Future<Result<TaskImportJob>> saveImportJob(TaskImportJob job);
  Future<Result<List<TaskNotification>>> reviewHistory(String workspace);
  Future<Result<List<TaskNotification>>> notifications(String workspace);
  Future<Result<void>> readNotifications(String workspace, {String? id});
}
