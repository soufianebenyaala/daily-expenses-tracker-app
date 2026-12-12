import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';

/// Authentication backend (Supabase Auth in the data layer).
/// Methods throw `AuthFailure`.
abstract interface class AuthRepository {
  /// The user of the restored or current session, if any.
  AuthUser? get currentUser;

  /// Emits on sign-in, sign-out, token refresh and password recovery.
  Stream<AuthChange> get changes;

  /// [language] is the app language in use (en, fr or ar); the new
  /// profile starts with it (T60).
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    String? language,
  });

  Future<AuthUser> signIn({required String email, required String password});

  Future<void> signOut();

  /// Permanently deletes the signed-in account and all its cloud data,
  /// then ends the session on this device (T65). Needs a connection.
  Future<void> deleteAccount();

  /// Sends a reset link that opens the app via the auth deep link.
  Future<void> sendPasswordReset(String email);

  /// Sets a new password for the current (recovery) session.
  Future<void> updatePassword(String newPassword);
}
