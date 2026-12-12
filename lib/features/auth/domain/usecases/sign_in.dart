import 'package:daily_expenses_tracker/features/auth/domain/auth_validators.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';

class SignIn {
  const SignIn(this._repository);

  final AuthRepository _repository;

  Future<AuthUser> call({required String email, required String password}) {
    if (!AuthValidators.isValidEmail(email) || password.isEmpty) {
      throw const AuthFailure(AuthErrorType.invalidCredentials);
    }
    return _repository.signIn(email: email.trim(), password: password);
  }
}
