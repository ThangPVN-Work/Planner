import '../../../../core/error/result.dart';
import '../entities/auth_identity.dart';
import '../entities/planner_session.dart';

abstract interface class AuthRepository {
  bool get isFirebaseConfigured;
  Stream<AuthIdentity?> watchIdentity();
  AuthIdentity? get currentIdentity;

  Future<Result<AuthIdentity>> signInWithGoogle();
  Future<Result<PlannerSession>> bootstrapSession();
  Future<Result<PlannerSession>> fetchCurrentSession();
  Future<Result<void>> revokeAllSessions();
  Future<Result<void>> signOut();
}
