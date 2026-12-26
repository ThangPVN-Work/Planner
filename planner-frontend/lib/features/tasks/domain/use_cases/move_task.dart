import '../../../../core/error/result.dart';
import '../entities/planner_task.dart';
import '../repositories/task_repository.dart';

final class MoveTaskUseCase {
  const MoveTaskUseCase(this._repository);

  final TaskRepository _repository;

  Future<Result<PlannerTask>> execute(MoveTaskCommand command) =>
      _repository.moveTask(command);
}
