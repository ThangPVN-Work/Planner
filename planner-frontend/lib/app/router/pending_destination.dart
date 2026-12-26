/// Keeps internal destinations and one-time invitation data in memory.
final class PendingDestinationStore {
  String? _destination;
  String? _invitationToken;
  String? get pendingDestination => _destination;
  String? get pendingInvitationToken => _invitationToken;
  static final List<RegExp> _allowedPatterns = [
    RegExp(r'^/workspaces$'),
    RegExp(r'^/dashboard$'),
    RegExp(
      r'^/workspaces/[a-zA-Z0-9_-]+/(tasks|members|settings|repositories|graph)$',
    ),
    RegExp(r'^/workspaces/[a-zA-Z0-9_-]+/tasks/new$'),
    RegExp(r'^/workspaces/[a-zA-Z0-9_-]+/tasks/[a-zA-Z0-9_-]+$'),
    RegExp(
      r'^/workspaces/[a-zA-Z0-9_-]+/tasks/[a-zA-Z0-9_-]+/review/[a-zA-Z0-9_-]+$',
    ),
    RegExp(r'^/workspaces/[a-zA-Z0-9_-]+/tasks/[a-zA-Z0-9_-]+/progress$'),
    RegExp(r'^/join$'),
    RegExp(r'^/invitations/accept$'),
    RegExp(r'^/integrations/github/callback$'),
    RegExp(r'^/profile$'),
    RegExp(r'^/admin/users$'),
  ];
  bool isAllowedInternalUri(Uri uri) {
    if (uri.hasScheme || uri.hasAuthority) return false;
    final path = uri.path;
    if (!path.startsWith('/') || path.startsWith('//')) return false;
    return _allowedPatterns.any((pattern) => pattern.hasMatch(path));
  }

  void rememberDestination(Uri uri) {
    // Scrub fragment before storing destination.
    final sanitized = Uri(
      path: uri.path,
      queryParameters: uri.queryParameters.isEmpty ? null : uri.queryParameters,
    );
    if (isAllowedInternalUri(sanitized)) {
      _destination = sanitized.toString();
    }
  }

  String? consumeDestination() {
    final value = _destination;
    _destination = null;
    return value;
  }

  void captureInvitationFragment(String rawFragmentOrToken) {
    var candidate = rawFragmentOrToken.trim();
    if (candidate.startsWith('#')) {
      candidate = candidate.substring(1);
    }
    if (candidate.startsWith('token=')) {
      candidate = Uri.decodeComponent(candidate.substring('token='.length));
    }
    if (candidate.isNotEmpty && candidate.length <= 256) {
      _invitationToken = candidate;
    }
  }

  String? consumeInvitationToken() {
    final token = _invitationToken;
    _invitationToken = null;
    return token;
  }

  void clearAll() {
    _destination = null;
    _invitationToken = null;
  }
}
