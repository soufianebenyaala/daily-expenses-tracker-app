import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/reset_password.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_in.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_up.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_cubits.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/reset_password_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/sign_in_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/sign_up_page.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/pages/settings_page.dart';
import 'package:daily_expenses_tracker/features/sync/presentation/cubit/sync_cubit.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';

Widget wrap(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: child,
);

void main() {
  late MockAuthRepository repo;
  setUp(() => repo = MockAuthRepository());

  testWidgets('sign-in validates input before calling the backend', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        BlocProvider(
          create: (_) => SignInCubit(SignIn(repo)),
          child: const SignInPage(),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('signIn.submit')));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    verifyZeroInteractions(repo);
  });

  testWidgets('sign-in failure shows a safe message', (tester) async {
    when(
      () => repo.signIn(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenThrow(const AuthFailure(AuthErrorType.invalidCredentials, 'raw'));
    await tester.pumpWidget(
      wrap(
        BlocProvider(
          create: (_) => SignInCubit(SignIn(repo)),
          child: const SignInPage(),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('signIn.email')), 'a@b.co');
    await tester.enterText(find.byKey(const Key('signIn.password')), 'x');
    await tester.tap(find.byKey(const Key('signIn.submit')));
    await tester.pumpAndSettle();
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    expect(find.textContaining('raw'), findsNothing);
  });

  testWidgets('sign-up checks password rules and confirmation', (tester) async {
    await tester.pumpWidget(
      wrap(
        BlocProvider(
          create: (_) => SignUpCubit(SignUp(FakeAuthRepository())),
          child: const SignUpPage(),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('signUp.email')), 'a@b.co');
    await tester.enterText(find.byKey(const Key('signUp.password')), 'short');
    await tester.enterText(find.byKey(const Key('signUp.confirm')), 'other');
    await tester.tap(find.byKey(const Key('signUp.submit')));
    await tester.pump();
    expect(
      find.text('Use at least 8 characters with a letter and a number.'),
      findsWidgets,
    );
    expect(find.text('Passwords do not match.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('signUp.password')),
      'abcdefg1',
    );
    await tester.enterText(find.byKey(const Key('signUp.confirm')), 'abcdefg1');
    await tester.tap(find.byKey(const Key('signUp.submit')));
    await tester.pumpAndSettle();
    expect(find.text('Check your email'), findsOneWidget);
  });

  testWidgets('reset shows the same confirmation for any address', (
    tester,
  ) async {
    when(() => repo.sendPasswordReset(any())).thenAnswer((_) async {});
    await tester.pumpWidget(
      wrap(
        BlocProvider(
          create: (_) => ResetPasswordCubit(ResetPassword(repo)),
          child: const ResetPasswordPage(),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('reset.email')), 'a@b.co');
    await tester.tap(find.byKey(const Key('reset.submit')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'If an account exists for this email, a reset link is on its way.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('settings warns before deleting unsynced changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final userData = MockUserDataRepository();
    when(() => userData.pendingChangeCount(any())).thenAnswer((_) async => 2);
    when(() => userData.clearLocalData(any())).thenAnswer((_) async {});
    when(() => userData.initialize(any())).thenAnswer((_) async {});
    final auth = FakeAuthRepository()..currentUser = testUser;
    final bloc = AuthBloc(
      authRepository: auth,
      userData: userData,
      sessionUser: SessionUser(),
      statusNotifier: AuthStatusNotifier(),
    )..add(const AuthStarted());
    await tester.pumpWidget(
      wrap(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: bloc),
            BlocProvider(create: (_) => SyncCubit(FakeSyncController())),
            BlocProvider(create: (_) => fakeSettingsCubit()),
          ],
          child: const SettingsPage(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Signed in as a@test.dev'), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings.signOut')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.textContaining('2 changes have not been synced'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(bloc.state.status, AuthStatus.unauthenticated);
    verify(() => userData.clearLocalData(testUser.id)).called(1);
    await tester.runAsync(bloc.close);
  }, timeout: const Timeout(Duration(seconds: 20)));
}
