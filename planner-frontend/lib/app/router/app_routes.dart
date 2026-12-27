abstract final class AppRoutes {
  static const authGate = '/auth-gate';
  static const welcome = "/welcome";
  static const dashboard = "/dashboard";
  static const login = '/login';
  static const suspended = '/suspended';
  static const workspaces = '/workspaces';
  static const join = '/join';
  static const acceptInvitation = '/invitations/accept';
  static const githubCallback = '/integrations/github/callback';
  static const profile = '/profile';
  static const adminUsers = '/admin/users';

  static String workspaceTasks(
    String workspaceId, {
    String? view,
    String? topicId,
    String? q,
    bool? overdue,
  }) {
    final params = <String, String>{
      if (view != null && view.isNotEmpty) 'view': view,
      if (topicId != null && topicId.isNotEmpty) 'topicId': topicId,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (overdue == true) 'overdue': 'true',
    };
    final path = '/workspaces/$workspaceId/tasks';
    if (params.isEmpty) return path;
    return Uri(path: path, queryParameters: params).toString();
  }

  static String createTask(String workspaceId, {String? topicId}) {
    final path = '/workspaces/$workspaceId/tasks/new';
    if (topicId == null || topicId.isEmpty) return path;
    return Uri(path: path, queryParameters: {'topicId': topicId}).toString();
  }

  static String taskDetail(String workspaceId, String taskId) =>
      '/workspaces/$workspaceId/tasks/$taskId';

  static String submissionReview(
    String workspaceId,
    String taskId,
    String updateId,
  ) => '/workspaces/$workspaceId/tasks/$taskId/review/$updateId';

  static String workspaceRepositories(String workspaceId) =>
      '/workspaces/$workspaceId/repositories';

  static String workspaceMembers(String workspaceId) =>
      '/workspaces/$workspaceId/members';

  static String workspaceSettings(String workspaceId) =>
      '/workspaces/$workspaceId/settings';

  static String workspaceGraph(String workspaceId) =>
      '/workspaces/$workspaceId/graph';
}
