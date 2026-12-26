/// Reads the workspace scope from an application location.
abstract final class WorkspaceNavigation {
  static String? extractWorkspaceId(Uri uri) {
    final segments = uri.pathSegments;
    if (segments.length >= 2 && segments[0] == 'workspaces') {
      return segments[1];
    }
    return null;
  }
}
