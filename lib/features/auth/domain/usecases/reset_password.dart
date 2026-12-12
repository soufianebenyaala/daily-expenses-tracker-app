import 'package:daily_expenses_tracker/features/auth/domain/auth_validators.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';

/// Requests a password-reset email.
class ResetPassword {
  const ResetPassword(this._repository);

  final AuthRepository _repository;

  Future<void> call(String email) {
    if (!AuthValidators.isValidEmail(email)) {
      throw const AuthFailure(AuthErrorType.invalidEmail);
    }
    return _repository.sendPasswordReset(email.trim());
  }
}
