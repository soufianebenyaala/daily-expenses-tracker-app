import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:equatable/equatable.dart';

enum AuthFormStatus { idle, submitting, success, failure }

/// Shared state for the auth forms (sign in, sign up, reset, new password).
class AuthFormState extends Equatable {
  const AuthFormState({
    this.status = AuthFormStatus.idle,
    this.error,
    this.needsEmailConfirmation = false,
  });

  final AuthFormStatus status;
  final AuthErrorType? error;

  /// Sign-up succeeded but the email must be confirmed before signing in.
  final bool needsEmailConfirmation;

  bool get isSubmitting => status == AuthFormStatus.submitting;

  @override
  List<Object?> get props => [status, error, needsEmailConfirmation];
}
