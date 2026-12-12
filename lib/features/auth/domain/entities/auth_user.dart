import 'package:equatable/equatable.dart';

/// The signed-in account, independent of Supabase types.
class AuthUser extends Equatable {
  const AuthUser({required this.id, this.email});

  final String id;
  final String? email;

  @override
  List<Object?> get props => [id, email];
}

/// A change in authentication reported by the backend.
class AuthChange extends Equatable {
  const AuthChange({this.user, this.isPasswordRecovery = false});

  /// Null when signed out.
  final AuthUser? user;

  /// True when the user opened a password-reset link and must choose a new
  /// password before continuing.
  final bool isPasswordRecovery;

  @override
  List<Object?> get props => [user, isPasswordRecovery];
}

/// Outcome of a sign-up request.
enum SignUpResult {
  /// Account created and signed in (email confirmation disabled).
  signedIn,

  /// Account created; the user must confirm their email first.
  confirmationRequired,
}
