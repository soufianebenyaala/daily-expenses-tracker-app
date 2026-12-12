import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/reset_password.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_in.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_up.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/update_password.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Runs one auth action and reports submitting/success/failure.
abstract class _AuthFormCubit extends Cubit<AuthFormState> {
  _AuthFormCubit() : super(const AuthFormState());

  Future<void> run(Future<AuthFormState> Function() action) async {
    if (state.isSubmitting) return;
    emit(const AuthFormState(status: AuthFormStatus.submitting));
    try {
      emit(await action());
    } on AuthFailure catch (f) {
      emit(AuthFormState(status: AuthFormStatus.failure, error: f.type));
    } on Object {
      emit(
        const AuthFormState(
          status: AuthFormStatus.failure,
          error: AuthErrorType.unknown,
        ),
      );
    }
  }
}

const _success = AuthFormState(status: AuthFormStatus.success);

/// Sign-in form (T23). On success the AuthBloc sees the new session and the
/// router leaves the auth screens.
class SignInCubit extends _AuthFormCubit {
  SignInCubit(this._signIn);

  final SignIn _signIn;

  Future<void> submit({required String email, required String password}) =>
      run(() async {
        await _signIn(email: email, password: password);
        return _success;
      });
}

/// Sign-up form (T22).
class SignUpCubit extends _AuthFormCubit {
  SignUpCubit(this._signUp);

  final SignUp _signUp;

  Future<void> submit({
    required String email,
    required String password,
    String? language,
  }) => run(() async {
    final result = await _signUp(
      email: email,
      password: password,
      language: language,
    );
    return AuthFormState(
      status: AuthFormStatus.success,
      needsEmailConfirmation: result == SignUpResult.confirmationRequired,
    );
  });
}

/// Password-reset request form (T24).
class ResetPasswordCubit extends _AuthFormCubit {
  ResetPasswordCubit(this._resetPassword);

  final ResetPassword _resetPassword;

  Future<void> submit(String email) => run(() async {
    await _resetPassword(email);
    return _success;
  });
}

/// New-password form shown after opening a reset link (T24).
class UpdatePasswordCubit extends _AuthFormCubit {
  UpdatePasswordCubit(this._updatePassword);

  final UpdatePassword _updatePassword;

  Future<void> submit(String password) => run(() async {
    await _updatePassword(password);
    return _success;
  });
}
