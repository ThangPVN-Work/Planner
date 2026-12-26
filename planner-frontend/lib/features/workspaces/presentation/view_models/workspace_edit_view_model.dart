import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../../../app/di/session_provider.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/workspace.dart';

final workspaceEditViewModelProvider = Provider(WorkspaceEditViewModel.new);

class WorkspaceEditViewModel {
  WorkspaceEditViewModel(this.ref);
  final Ref ref;
  Future<Result<Workspace>> save({
    required Workspace workspace,
    required String name,
    required String description,
    required int weekStartsOn,
  }) async {
    final result = await ref
        .read(workspaceRepositoryProvider)
        .updateWorkspace(
          workspaceId: workspace.id,
          name: name,
          description: description,
          weekStartsOn: weekStartsOn,
          expectedVersion: workspace.version,
        );
    if (ref.mounted && result.isSuccess) {
      ref.invalidate(activeWorkspaceProvider(workspace.id));
      ref.invalidate(accountWorkspacesProvider);
    }
    return result;
  }
}
