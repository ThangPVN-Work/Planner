import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/platform/google_sign_in_gateway.dart';
import '../../domain/entities/auth_identity.dart';

final class FirebaseAuthDataSource {
  const FirebaseAuthDataSource(this._gateway);

  final GoogleSignInGateway _gateway;

  bool get isConfigured => _gateway.isConfigured;

  Stream<AuthIdentity?> watchIdentity() =>
      _gateway.authStateChanges().map(_mapUser);

  AuthIdentity? get currentIdentity => _mapUser(_gateway.currentUser);

  Future<AuthIdentity> signInWithGoogle() async {
    final credential = await _gateway.signIn();
    final mapped = _mapUser(credential.user ?? _gateway.currentUser);
    if (mapped == null) {
      throw StateError(AppStrings.authKhongNhanDuocThongTinNguoiDung);
    }
    return mapped;
  }

  Future<void> signOut() => _gateway.signOut();

  AuthIdentity? _mapUser(User? user) {
    if (user == null) return null;
    return AuthIdentity(
      firebaseUid: user.uid,
      email: user.email,
      emailVerified: user.emailVerified,
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }
}
