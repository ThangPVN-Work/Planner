import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_error_mapper.dart';
import '../../domain/entities/auth_identity.dart';
import '../../domain/entities/planner_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../data_sources/firebase_auth_data_source.dart';
import '../data_sources/planner_session_data_source.dart';

final class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required FirebaseAuthDataSource firebaseDataSource,
    required PlannerSessionDataSource sessionDataSource,
  }) : _firebase = firebaseDataSource,
       _session = sessionDataSource;

  final FirebaseAuthDataSource _firebase;
  final PlannerSessionDataSource _session;

  @override
  bool get isFirebaseConfigured => _firebase.isConfigured;

  @override
  Stream<AuthIdentity?> watchIdentity() => _firebase.watchIdentity();

  @override
  AuthIdentity? get currentIdentity => _firebase.currentIdentity;

  @override
  Future<Result<AuthIdentity>> signInWithGoogle() async {
    try {
      final identity = await _firebase.signInWithGoogle();
      return Success(identity);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'popup-closed-by-user' ||
          error.code == 'cancelled-popup-request') {
        return const Failed(
          Failure(
            FailureCodes.authCancelled,
            AppStrings.authBanDaDongCuaSoDangNhap,
          ),
        );
      }
      return Failed(
        Failure(
          error.code.toUpperCase(),
          error.message ?? AppStrings.authDangNhapGoogleKhongThanhCong,
        ),
      );
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<PlannerSession>> bootstrapSession() async {
    try {
      final dto = await _session.bootstrap();
      return Success(dto.toEntity());
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<PlannerSession>> fetchCurrentSession() async {
    try {
      final dto = await _session.fetchMe();
      return Success(dto.toEntity());
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<void>> revokeAllSessions() async {
    try {
      await _session.revokeSessions();
      return const Success(null);
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _firebase.signOut();
      return const Success(null);
    } catch (error) {
      return Failed(ApiErrorMapper.fromUnknown(error));
    }
  }
}
