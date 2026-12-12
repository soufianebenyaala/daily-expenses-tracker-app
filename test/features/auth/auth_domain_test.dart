import 'package:daily_expenses_tracker/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/auth_validators.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/reset_password.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_in.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_up.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/update_password.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../helpers/fakes.dart';

Matcher failsWith(AuthErrorType t) =>
    throwsA(isA<AuthFailure>().having((f) => f.type, 'type', t));

void main() {
  group('AuthValidators', () {
    test('email', () {
      expect(AuthValidators.isValidEmail(' a@b.co '), isTrue);
      expect(AuthValidators.isValidEmail('a@b'), isFalse);
      expect(AuthValidators.isValidEmail('no at.com'), isFalse);
    });

    test('password needs 8+ chars, a letter and a digit', () {
      expect(AuthValidators.isValidPassword('abcdefg1'), isTrue);
      expect(AuthValidators.isValidPassword('abc1'), isFalse);
      expect(AuthValidators.isValidPassword('abcdefgh'), isFalse);
      expect(AuthValidators.isValidPassword('12345678'), isFalse);
    });
  });

  group('use cases validate before calling the backend', () {
    late MockAuthRepository repo;
    setUp(() => repo = MockAuthRepository());

    test('sign up rejects bad email and weak password', () {
      expect(
        () => SignUp(repo)(email: 'bad', password: 'abcdefg1'),
        failsWith(AuthErrorType.invalidEmail),
      );
      expect(
        () => SignUp(repo)(email: 'a@b.co', password: 'short'),
        failsWith(AuthErrorType.weakPassword),
      );
      verifyZeroInteractions(repo);
    });

    test('sign in trims the email', () async {
      when(
        () => repo.signIn(email: 'a@b.co', password: 'pw'),
      ).thenAnswer((_) async => testUser);
      expect(await SignIn(repo)(email: ' a@b.co ', password: 'pw'), testUser);
    });

    test('reset and update password validate input', () {
      expect(
        () => ResetPassword(repo)('x'),
        failsWith(AuthErrorType.invalidEmail),
      );
      expect(
        () => UpdatePassword(repo)('weak'),
        failsWith(AuthErrorType.weakPassword),
      );
    });
  });

  group('Supabase error mapping exposes no backend details', () {
    AuthErrorType map(sb.AuthException e) =>
        SupabaseAuthRepository.mapAuthError(e);

    test('maps known codes', () {
      expect(
        map(const sb.AuthApiException('x', code: 'invalid_credentials')),
        AuthErrorType.invalidCredentials,
      );
      expect(
        map(const sb.AuthApiException('x', code: 'email_not_confirmed')),
        AuthErrorType.emailNotConfirmed,
      );
      expect(
        map(const sb.AuthApiException('x', code: 'user_already_exists')),
        AuthErrorType.emailAlreadyInUse,
      );
      expect(
        map(const sb.AuthApiException('x', code: 'over_email_send_rate_limit')),
        AuthErrorType.rateLimited,
      );
      expect(map(sb.AuthRetryableFetchException()), AuthErrorType.network);
      expect(
        map(const sb.AuthApiException('x', statusCode: '429')),
        AuthErrorType.rateLimited,
      );
      expect(
        map(const sb.AuthApiException('internal details')),
        AuthErrorType.unknown,
      );
    });
  });
}
