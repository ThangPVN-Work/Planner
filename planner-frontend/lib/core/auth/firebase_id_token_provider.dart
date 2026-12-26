import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'id_token_provider.dart';

final class FirebaseIdTokenProvider implements IdTokenProvider {
  FirebaseIdTokenProvider([this._overrideAuth]);

  final FirebaseAuth? _overrideAuth;
  Future<String?>? _refreshing;

  FirebaseAuth? get _auth {
    if (_overrideAuth != null) return _overrideAuth;
    return Firebase.apps.isEmpty ? null : FirebaseAuth.instance;
  }

  @override
  Future<String?> getToken({bool forceRefresh = false}) async {
    final user = _auth?.currentUser;
    if (user == null) return null;
    if (!forceRefresh) return user.getIdToken();

    final inflight = _refreshing;
    if (inflight != null) return inflight;

    final future = user.getIdToken(true);
    _refreshing = future;
    try {
      return await future;
    } finally {
      if (identical(_refreshing, future)) {
        _refreshing = null;
      }
    }
  }
}
