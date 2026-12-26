final class AuthIdentity {
  const AuthIdentity({
    required this.firebaseUid,
    required this.email,
    required this.emailVerified,
    this.displayName,
    this.photoUrl,
  });

  final String firebaseUid;
  final String? email;
  final bool emailVerified;
  final String? displayName;
  final String? photoUrl;
}
