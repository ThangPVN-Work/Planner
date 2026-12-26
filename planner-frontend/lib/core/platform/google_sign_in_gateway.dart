import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'google_sign_in_android.dart';
import 'google_sign_in_web.dart';

abstract interface class GoogleSignInGateway {
  bool get isConfigured;
  Stream<User?> authStateChanges();
  User? get currentUser;
  Future<UserCredential> signIn();
  Future<void> signOut();

  factory GoogleSignInGateway.platform() {
    if (kIsWeb) return GoogleSignInWebGateway();
    return GoogleSignInAndroidGateway();
  }
}

FirebaseAuth? resolveFirebaseAuthOrNull() =>
    Firebase.apps.isEmpty ? null : FirebaseAuth.instance;
