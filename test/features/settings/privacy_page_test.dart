import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/pages/privacy_page.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';

void main() {
  testWidgets('privacy page explains storage and deletion needs a check', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final userData = MockUserDataRepository();
    when(() => userData.initialize(any())).thenAnswer((_) async {});
    when(() => userData.clearLocalData(any())).thenAnswer((_) async {});
    final auth = FakeAuthRepository()..currentUser = testUser;
    final bloc = AuthBloc(
      authRepository: auth,
      userData: userData,
      sessionUser: SessionUser(),
      statusNotifier: AuthStatusNotifier(),
    )..add(const AuthStarted());
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: BlocProvider.value(value: bloc, child: const PrivacyPage()),
      ),
    );
    await tester.pump();
    expect(find.text('On this phone'), findsOneWidget);
    expect(find.text('In your account'), findsOneWidget);
    expect(find.text('When you sign out'), findsOneWidget);

    await tester.tap(find.byKey(const Key('privacy.delete')));
    await tester.pumpAndSettle();
    final confirm = find.byKey(const Key('delete.confirm'));
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.tap(find.byKey(const Key('delete.understand')));
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(auth.deleteCalls, 1);
    expect(bloc.state.status, AuthStatus.unauthenticated);
    verify(() => userData.clearLocalData(testUser.id)).called(1);
    await tester.runAsync(bloc.close);
  });
}
