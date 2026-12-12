import 'dart:async';

import 'package:daily_expenses_tracker/core/errors/app_logger.dart';
import 'package:daily_expenses_tracker/core/network/supabase_initializer.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// [AuthRepository] backed by Supabase Auth.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth, {this._deleteAccountRpc});

  final sb.GoTrueClient _auth;

  /// Calls the `delete_my_account` database function (migration 0700).
  final Future<void> Function()? _deleteAccountRpc;

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Stream<AuthChange> get changes => _auth.onAuthStateChange.map(
    (state) => AuthChange(
      user: _toUser(state.session?.user),
      isPasswordRecovery: state.event == sb.AuthChangeEvent.passwordRecovery,
    ),
  );

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    String? language,
  }) => _guard(() async {
    final response = await _auth.signUp(
      email: email,
      password: password,
      data: language == null ? null : {'language': language},
      emailRedirectTo: authRedirectUrl,
    );
    // With email confirmation on, Supabase returns a user but no session.
    // It also returns no session (and no error) for an already registered
    // address, so both cases show the same "check your email" message and
    // do not reveal which emails have accounts.
    return response.session == null
        ? SignUpResult.confirmationRequired
        : SignUpResult.signedIn;
  });

  @override
  Future<AuthUser> signIn({required String email, required String password}) =>
      _guard(() async {
        final response = await _auth.signInWithPassword(
          email: email,
          password: password,
        );
        final user = _toUser(response.user);
        if (user == null) {
          throw const AuthFailure(AuthErrorType.invalidCredentials);
        }
        return user;
      });

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  Future<void> deleteAccount() => _guard(() async {
    final rpc = _deleteAccountRpc;
    if (rpc == null) throw const AuthFailure(AuthErrorType.unknown);
    try {
      await rpc();
    } on sb.PostgrestException catch (e) {
      AppLogger.info('Account deletion refused (code ${e.code})');
      throw const AuthFailure(AuthErrorType.unknown);
    }
    // The user no longer exists on the server: end the session locally.
    await _auth.signOut(scope: sb.SignOutScope.local);
  });

  @override
  Future<void> sendPasswordReset(String email) => _guard(
    () => _auth.resetPasswordForEmail(email, redirectTo: authRedirectUrl),
  );

  @override
  Future<void> updatePassword(String newPassword) =>
      _guard(() => _auth.updateUser(sb.UserAttributes(password: newPassword)));

  static AuthUser? _toUser(sb.User? user) =>
      user == null ? null : AuthUser(id: user.id, email: user.email);

  /// Converts Supabase exceptions into safe [AuthFailure]s.
  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on sb.AuthException catch (e) {
      final type = mapAuthError(e);
      // Log the category and status only; messages may echo user input.
      AppLogger.info('Auth error: ${type.name} (status ${e.statusCode})');
      throw AuthFailure(type);
    } on Exception catch (e, s) {
      AppLogger.error('Unexpected auth error', e, s);
      throw const AuthFailure(AuthErrorType.unknown);
    }
  }

  /// Exposed for tests.
  static AuthErrorType mapAuthError(sb.AuthException e) {
    if (e is sb.AuthRetryableFetchException) return AuthErrorType.network;
    if (e is sb.AuthWeakPasswordException) return AuthErrorType.weakPassword;
    if (e is sb.AuthSessionMissingException) {
      return AuthErrorType.sessionExpired;
    }
    switch (e.code) {
      case 'invalid_credentials':
        return AuthErrorType.invalidCredentials;
      case 'email_not_confirmed':
        return AuthErrorType.emailNotConfirmed;
      case 'user_already_exists':
      case 'email_exists':
        return AuthErrorType.emailAlreadyInUse;
      case 'weak_password':
        return AuthErrorType.weakPassword;
      case 'email_address_invalid':
      case 'validation_failed':
        return AuthErrorType.invalidEmail;
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return AuthErrorType.rateLimited;
      case 'session_expired':
      case 'session_not_found':
      case 'refresh_token_not_found':
        return AuthErrorType.sessionExpired;
    }
    if (e.statusCode == '429') return AuthErrorType.rateLimited;
    return AuthErrorType.unknown;
  }
}
