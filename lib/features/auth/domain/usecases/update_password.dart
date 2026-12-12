import 'package:daily_expenses_tracker/features/auth/domain/auth_validators.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';

/// Sets a new password after opening a reset link.
class UpdatePassword {
  const UpdatePassword(this._repository);

  final AuthRepository _repository;

  Future<void> call(String newPassword) {
    if (!AuthValidators.isValidPassword(newPassword)) {
      throw const AuthFailure(AuthErrorType.weakPassword);
    }
    return _repository.updatePassword(newPassword);
  }
}
