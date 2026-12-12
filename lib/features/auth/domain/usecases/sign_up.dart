import 'package:daily_expenses_tracker/features/auth/domain/auth_validators.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';

class SignUp {
  const SignUp(this._repository);

  final AuthRepository _repository;

  Future<SignUpResult> call({
    required String email,
    required String password,
    String? language,
  }) {
    if (!AuthValidators.isValidEmail(email)) {
      throw const AuthFailure(AuthErrorType.invalidEmail);
    }
    if (!AuthValidators.isValidPassword(password)) {
      throw const AuthFailure(AuthErrorType.weakPassword);
    }
    return _repository.signUp(
      email: email.trim(),
      password: password,
      language: language,
    );
  }
}
