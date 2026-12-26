import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'google_sign_in_gateway.dart';

final class GoogleSignInWebGateway implements GoogleSignInGateway {
  @override
  bool get isConfigured => resolveFirebaseAuthOrNull() != null;

  @override
  Stream<User?> authStateChanges() =>
      resolveFirebaseAuthOrNull()?.userChanges() ?? Stream<User?>.value(null);

  @override
  User? get currentUser => resolveFirebaseAuthOrNull()?.currentUser;

  @override
  Future<UserCredential> signIn() async {
    final auth = resolveFirebaseAuthOrNull();
    if (auth == null) {
      throw StateError(AppStrings.appFirebaseChuaDuocKhoiTaoTrenMoi);
    }
    final provider = GoogleAuthProvider()
      ..setCustomParameters(const {'prompt': 'select_account'});
    return auth.signInWithPopup(provider);
  }

  @override
  Future<void> signOut() async {
    await resolveFirebaseAuthOrNull()?.signOut();
  }
}
