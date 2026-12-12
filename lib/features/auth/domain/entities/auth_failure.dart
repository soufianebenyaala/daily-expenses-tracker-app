import 'package:daily_expenses_tracker/core/errors/failures.dart';

/// Safe categories of authentication errors. The UI maps each one to a
/// localized message; backend details are never shown (T22-T23).
enum AuthErrorType {
  invalidCredentials,
  emailNotConfirmed,
  emailAlreadyInUse,
  weakPassword,
  invalidEmail,
  rateLimited,
  network,
  sessionExpired,
  unknown,
}

class AuthFailure extends Failure {
  const AuthFailure(this.type, [String message = 'Authentication failed'])
    : super(message);

  final AuthErrorType type;
}
