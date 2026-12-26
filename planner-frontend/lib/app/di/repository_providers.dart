import '../../features/tasks/data/repositories/task_tools_repository_impl.dart';
import '../../features/tasks/domain/repositories/task_tools_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/admin/data/data_sources/admin_remote_data_source.dart';
import '../../features/admin/data/repositories/admin_repository_impl.dart';
import '../../features/admin/domain/repositories/admin_repository.dart';
import '../../features/assets/data/repositories/asset_repository_impl.dart';
import '../../features/assets/domain/repositories/asset_repository.dart';
import '../../features/assets/domain/use_cases/upload_task_asset.dart';
import '../../features/auth/data/data_sources/firebase_auth_data_source.dart';
import '../../features/auth/data/data_sources/planner_session_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/use_cases/bootstrap_session.dart';
import '../../features/github_integrations/data/data_sources/github_integration_remote_data_source.dart';
import '../../features/github_integrations/data/repositories/github_integration_repository_impl.dart';
import '../../features/github_integrations/domain/repositories/github_integration_repository.dart';
import '../../features/github_integrations/domain/use_cases/complete_installation.dart';
import '../../features/graph/data/data_sources/graph_remote_data_source.dart';
import '../../features/graph/data/repositories/graph_repository_impl.dart';
import '../../features/graph/domain/repositories/graph_repository.dart';
import '../../features/profile/data/data_sources/profile_remote_data_source.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/task_reviews/data/repositories/task_review_repository_impl.dart';
import '../../features/task_reviews/domain/repositories/task_review_repository.dart';
import '../../features/task_reviews/domain/use_cases/submit_task.dart';
import '../../features/task_updates/data/repositories/task_update_repository_impl.dart';
import '../../features/task_updates/domain/repositories/task_update_repository.dart';
import '../../features/tasks/data/repositories/task_repository_impl.dart';
import '../../features/tasks/domain/repositories/task_repository.dart';
import '../../features/tasks/domain/use_cases/move_task.dart';
import '../../features/topics/data/repositories/topic_repository_impl.dart';
import '../../features/topics/domain/repositories/topic_repository.dart';
import '../../features/workspaces/data/data_sources/workspace_remote_data_source.dart';
import '../../features/workspaces/data/repositories/workspace_repository_impl.dart';
import '../../features/workspaces/domain/repositories/workspace_repository.dart';
import '../../features/workspaces/domain/use_cases/accept_invitation.dart';
import 'core_providers.dart';
import 'demo_repositories.dart';

final demoStoreProvider = Provider<DemoStore>((ref) => DemoStore());

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoAuthRepository(ref.watch(demoStoreProvider));
  }
  return AuthRepositoryImpl(
    firebaseDataSource: FirebaseAuthDataSource(
      ref.watch(googleSignInGatewayProvider),
    ),
    sessionDataSource: PlannerSessionDataSource(ref.watch(apiClientProvider)),
  );
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoProfileRepository(ref.watch(demoStoreProvider));
  }
  return ProfileRepositoryImpl(
    ProfileRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoAdminRepository(ref.watch(demoStoreProvider));
  }
  return AdminRepositoryImpl(
    AdminRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final workspaceRepositoryProvider = Provider<WorkspaceRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoWorkspaceRepository(ref.watch(demoStoreProvider));
  }
  return WorkspaceRepositoryImpl(
    WorkspaceRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final githubIntegrationRepositoryProvider =
    Provider<GithubIntegrationRepository>((ref) {
      if (ref.watch(demoModeProvider)) {
        return DemoGithubRepository(ref.watch(demoStoreProvider));
      }
      return GithubIntegrationRepositoryImpl(
        GithubIntegrationRemoteDataSource(ref.watch(apiClientProvider)),
      );
    });

final topicRepositoryProvider = Provider<TopicRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoTopicRepository(ref.watch(demoStoreProvider));
  }
  return TopicRepositoryImpl(
    TopicRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoTaskRepository(ref.watch(demoStoreProvider));
  }
  return TaskRepositoryImpl(TaskRemoteDataSource(ref.watch(apiClientProvider)));
});

final graphRepositoryProvider = Provider<GraphRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoGraphRepository(ref.watch(demoStoreProvider));
  }
  return GraphRepositoryImpl(
    GraphRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final taskUpdateRepositoryProvider = Provider<TaskUpdateRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoTaskUpdateRepository(ref.watch(demoStoreProvider));
  }
  return TaskUpdateRepositoryImpl(ref.watch(apiClientProvider));
});

final taskReviewRepositoryProvider = Provider<TaskReviewRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoTaskReviewRepository(ref.watch(demoStoreProvider));
  }
  return TaskReviewRepositoryImpl(ref.watch(apiClientProvider));
});

final assetRepositoryProvider = Provider<AssetRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoAssetRepository(ref.watch(demoStoreProvider));
  }
  return AssetRepositoryImpl(
    remote: AssetRemoteDataSource(ref.watch(apiClientProvider)),
    r2Upload: R2UploadDataSource(ref.watch(uploadClientProvider)),
  );
});

// Use cases
final bootstrapSessionUseCaseProvider = Provider<BootstrapSessionUseCase>(
  (ref) => BootstrapSessionUseCase(ref.watch(authRepositoryProvider)),
);

final acceptInvitationUseCaseProvider = Provider<AcceptInvitationUseCase>(
  (ref) => AcceptInvitationUseCase(ref.watch(workspaceRepositoryProvider)),
);

final moveTaskUseCaseProvider = Provider<MoveTaskUseCase>(
  (ref) => MoveTaskUseCase(ref.watch(taskRepositoryProvider)),
);

final submitTaskUseCaseProvider = Provider<SubmitTaskUseCase>(
  (ref) => SubmitTaskUseCase(ref.watch(taskReviewRepositoryProvider)),
);

final uploadTaskAssetUseCaseProvider = Provider<UploadTaskAssetUseCase>(
  (ref) => UploadTaskAssetUseCase(ref.watch(assetRepositoryProvider)),
);

final completeInstallationUseCaseProvider =
    Provider<CompleteInstallationUseCase>(
      (ref) => CompleteInstallationUseCase(
        ref.watch(githubIntegrationRepositoryProvider),
      ),
    );
final taskToolsRepositoryProvider = Provider<TaskToolsRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return DemoTaskToolsRepository(ref.watch(demoStoreProvider));
  }
  return TaskToolsRepositoryImpl(ref.watch(apiClientProvider));
});
