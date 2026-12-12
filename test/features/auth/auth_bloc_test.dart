import 'package:bloc_test/bloc_test.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late MockUserDataRepository userData;
  late SessionUser session;
  late AuthStatusNotifier status;

  AuthBloc build() => AuthBloc(
    authRepository: auth,
    userData: userData,
    sessionUser: session,
    statusNotifier: status,
  );

  setUp(() {
    auth = FakeAuthRepository();
    userData = MockUserDataRepository();
    session = SessionUser();
    status = AuthStatusNotifier();
    when(() => userData.initialize(any())).thenAnswer((_) async {});
    when(() => userData.clearLocalData(any())).thenAnswer((_) async {});
    when(() => userData.pendingChangeCount(any())).thenAnswer((_) async => 0);
  });

  blocTest<AuthBloc, AuthState>(
    'restores a saved session, provisions defaults and scopes data',
    setUp: () => auth.currentUser = testUser,
    build: build,
    act: (b) => b.add(const AuthStarted()),
    expect: () => [
      const AuthState(status: AuthStatus.authenticated, user: testUser),
    ],
    verify: (_) {
      verify(() => userData.initialize(testUser.id)).called(1);
      expect(session.id, testUser.id);
      expect(status.value, AuthStatus.authenticated);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'without a session the user is signed out',
    build: build,
    act: (b) => b.add(const AuthStarted()),
    expect: () => [const AuthState(status: AuthStatus.unauthenticated)],
    verify: (_) {
      expect(session.id, isNull);
      expect(status.value, AuthStatus.unauthenticated);
      verifyNever(() => userData.initialize(any()));
    },
  );

  blocTest<AuthBloc, AuthState>(
    'observes sign-in and token refresh; provisions only once per user',
    build: build,
    act: (b) async {
      b.add(const AuthStarted());
      await Future<void>.delayed(Duration.zero);
      auth.controller
        ..add(const AuthChange(user: testUser))
        ..add(const AuthChange(user: testUser));
    },
    wait: const Duration(milliseconds: 10),
    expect: () => [
      const AuthState(status: AuthStatus.unauthenticated),
      const AuthState(status: AuthStatus.authenticated, user: testUser),
    ],
    verify: (_) => verify(() => userData.initialize(testUser.id)).called(1),
  );

  blocTest<AuthBloc, AuthState>(
    'stays usable offline when provisioning fails',
    setUp: () {
      auth.currentUser = testUser;
      when(() => userData.initialize(any())).thenThrow(Exception('offline'));
    },
    build: build,
    act: (b) => b.add(const AuthStarted()),
    expect: () => [
      const AuthState(status: AuthStatus.authenticated, user: testUser),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'password recovery link forces the new-password state until completed',
    build: build,
    act: (b) async {
      b.add(const AuthStarted());
      await Future<void>.delayed(Duration.zero);
      auth.controller.add(
        const AuthChange(user: testUser, isPasswordRecovery: true),
      );
      await Future<void>.delayed(Duration.zero);
      // A token refresh must not skip the new-password screen.
      auth.controller.add(const AuthChange(user: testUser));
      await Future<void>.delayed(Duration.zero);
      b.add(const AuthPasswordRecoveryCompleted());
    },
    wait: const Duration(milliseconds: 10),
    expect: () => [
      const AuthState(status: AuthStatus.unauthenticated),
      const AuthState(status: AuthStatus.passwordRecovery, user: testUser),
      const AuthState(status: AuthStatus.authenticated, user: testUser),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'sign-out asks first when unsynced changes exist',
    setUp: () {
      auth.currentUser = testUser;
      when(() => userData.pendingChangeCount(any())).thenAnswer((_) async => 3);
    },
    build: build,
    seed: () =>
        const AuthState(status: AuthStatus.authenticated, user: testUser),
    act: (b) => b.add(const AuthSignOutRequested()),
    expect: () => [
      const AuthState(
        status: AuthStatus.authenticated,
        user: testUser,
        pendingChangesBeforeSignOut: 3,
      ),
    ],
    verify: (_) => verifyNever(() => userData.clearLocalData(any())),
  );

  blocTest<AuthBloc, AuthState>(
    'confirmed sign-out signs out and clears the local cache',
    setUp: () => auth.currentUser = testUser,
    build: build,
    seed: () =>
        const AuthState(status: AuthStatus.authenticated, user: testUser),
    act: (b) => b.add(const AuthSignOutRequested(confirmed: true)),
    expect: () => [const AuthState(status: AuthStatus.unauthenticated)],
    verify: (_) {
      verify(() => userData.clearLocalData(testUser.id)).called(1);
      expect(session.id, isNull);
      expect(auth.currentUser, isNull);
    },
  );

  test('AuthState keeps failures safe', () {
    const s = AuthState(signOutError: AuthErrorType.network);
    expect(s.signOutError, AuthErrorType.network);
    expect(const AuthChange().user, isNull);
  });

  blocTest<AuthBloc, AuthState>(
    'account deletion signs out and clears this device',
    setUp: () => auth.currentUser = testUser,
    build: build,
    act: (b) async {
      b.add(const AuthStarted());
      await Future<void>.delayed(Duration.zero);
      b.add(const AuthDeleteAccountRequested());
    },
    skip: 1,
    expect: () => [
      const AuthState(
        status: AuthStatus.authenticated,
        user: testUser,
        deletingAccount: true,
      ),
      const AuthState(status: AuthStatus.unauthenticated),
    ],
    verify: (_) {
      expect(auth.deleteCalls, 1);
      verify(() => userData.clearLocalData(testUser.id)).called(1);
      expect(session.id, isNull);
      expect(status.value, AuthStatus.unauthenticated);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'failed account deletion keeps the account and local data',
    setUp: () => auth
      ..currentUser = testUser
      ..deleteError = const AuthFailure(AuthErrorType.network),
    build: build,
    act: (b) async {
      b.add(const AuthStarted());
      await Future<void>.delayed(Duration.zero);
      b.add(const AuthDeleteAccountRequested());
    },
    skip: 2,
    expect: () => [
      const AuthState(
        status: AuthStatus.authenticated,
        user: testUser,
        deleteAccountError: AuthErrorType.network,
      ),
    ],
    verify: (_) {
      verifyNever(() => userData.clearLocalData(any()));
      expect(session.id, testUser.id);
    },
  );
}
