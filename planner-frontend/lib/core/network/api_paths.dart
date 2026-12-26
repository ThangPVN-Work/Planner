/// Backend API resource paths, relative to ApiClient.baseUrl.
abstract final class ApiPaths {
  static const authBootstrap = '/auth/bootstrap';
  static const revokeSessions = '/auth/revoke-sessions';
  static const currentUser = '/users/me';
  static String adminUserStatus(String userId) => '/admin/users/$userId/status';
  static const githubSetup = '/github/setup';
  static const acceptInvitation = '/workspace-invitations/accept';
  static const workspaces = '/workspaces';
  static const joinWorkspace = '/workspaces/join';
  static String workspace(String workspaceId) => '/workspaces/$workspaceId';
  static String githubInstallationLink(String workspaceId) =>
      '/workspaces/$workspaceId/github/installation-link';
  static String githubRepositories(String workspaceId) =>
      '/workspaces/$workspaceId/github/repositories';
  static String availableGithubRepositories(String workspaceId) =>
      '/workspaces/$workspaceId/github/repositories/available';
  static String githubRepository(String workspaceId, String githubId) =>
      '/workspaces/$workspaceId/github/repositories/$githubId';
  static String workspaceGraph(String workspaceId) =>
      '/workspaces/$workspaceId/graph';
  static String importJobs(String workspaceId) =>
      '/workspaces/$workspaceId/imports';
  static String importJob(String workspaceId, String jobId) =>
      '/workspaces/$workspaceId/imports/$jobId';
  static String importJobTasks(String workspaceId, String jobId) =>
      '/workspaces/$workspaceId/imports/$jobId/tasks';
  static String invitations(String workspaceId) =>
      '/workspaces/$workspaceId/invitations';
  static String invitation(String workspaceId, String invitationId) =>
      '/workspaces/$workspaceId/invitations/$invitationId';
  static String joinCode(String workspaceId) =>
      '/workspaces/$workspaceId/join-code';
  static String rotateJoinCode(String workspaceId) =>
      '/workspaces/$workspaceId/join-code/rotate';
  static String leaveWorkspace(String workspaceId) =>
      '/workspaces/$workspaceId/leave';
  static String members(String workspaceId) =>
      '/workspaces/$workspaceId/members';
  static String member(String workspaceId, String userId) =>
      '/workspaces/$workspaceId/members/$userId';
  static String notifications(String workspaceId) =>
      '/workspaces/$workspaceId/notifications';
  static String readNotifications(String workspaceId) =>
      '/workspaces/$workspaceId/notifications/read';
  static String transferOwnership(String workspaceId) =>
      '/workspaces/$workspaceId/ownership-transfer';
  static String reviewHistory(String workspaceId) =>
      '/workspaces/$workspaceId/review-history';
  static String tasks(String workspaceId) => '/workspaces/$workspaceId/tasks';
  static String taskByKey(String workspaceId, String key) =>
      '/workspaces/$workspaceId/tasks/by-key/$key';
  static String task(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId';
  static String taskAssets(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/assets';
  static String completeTaskAsset(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/assets/complete';
  static String taskAssetUploadIntent(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/assets/upload-intents';
  static String taskAssetDownloadUrl(
    String workspaceId,
    String taskId,
    String assetId,
  ) => '/workspaces/$workspaceId/tasks/$taskId/assets/$assetId/download-url';
  static String taskAssignees(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/assignees';
  static String moveTask(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/move';
  static String reopenTask(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/reopen';
  static String taskReviews(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/reviews';
  static String startTask(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/start';
  static String taskSubmissions(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/submissions';
  static String taskUpdates(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/updates';
  static String taskUpdate(
    String workspaceId,
    String taskId,
    String updateId,
  ) => '/workspaces/$workspaceId/tasks/$taskId/updates/$updateId';
  static String taskWorkflow(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId/workflow';
  static String topics(String workspaceId) => '/workspaces/$workspaceId/topics';
  static String topic(String workspaceId, String topicId) =>
      '/workspaces/$workspaceId/topics/$topicId';
}
