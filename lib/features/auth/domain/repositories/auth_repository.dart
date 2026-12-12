import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';

/// Authentication backend (Supabase Auth in the data layer).
/// Methods throw `AuthFailure`.
abstract interface class AuthRepository {
  /// The user of the restored or current session, if any.
  AuthUser? get currentUser;

  /// Emits on sign-in, sign-out, token refresh and password recovery.
  Stream<AuthChange> get changes;

  Future<SignUpResult> signUp({
    required String email,
    required String password,
  });

  Future<AuthUser> signIn({required String email, required String password});

  Future<void> signOut();

  /// Sends a reset link that opens the app via the auth deep link.
  Future<void> sendPasswordReset(String email);

  /// Sets a new password for the current (recovery) session.
  Future<void> updatePassword(String newPassword);
}
