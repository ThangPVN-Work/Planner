import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'google_sign_in_gateway.dart';

final class GoogleSignInAndroidGateway implements GoogleSignInGateway {
  bool _initialized = false;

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
      throw StateError(AppStrings.appFirebaseChuaDuocCauHinhChoAndroid);
    }
    final google = GoogleSignIn.instance;
    if (!_initialized) {
      const webClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
      await google.initialize(
        serverClientId: webClientId.isEmpty ? null : webClientId,
      );
      _initialized = true;
    }
    final account = await google.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    return auth.signInWithCredential(credential);
  }

  @override
  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Proceed to Firebase signOut regardless of native plugin state.
    }
    await resolveFirebaseAuthOrNull()?.signOut();
  }
}
