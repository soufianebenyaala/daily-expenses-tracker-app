import 'package:daily_expenses_tracker/app/router/app_routes.dart';
import 'package:daily_expenses_tracker/app/router/auth_redirect.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? go(AuthStatus s, String loc) =>
      authRedirect(status: s, location: loc);

  test('unknown status shows the splash screen', () {
    expect(go(AuthStatus.unknown, AppRoutes.home), AppRoutes.splash);
    expect(go(AuthStatus.unknown, AppRoutes.splash), isNull);
  });

  test('signed-out users are limited to auth routes', () {
    expect(go(AuthStatus.unauthenticated, AppRoutes.home), AppRoutes.signIn);
    expect(
      go(AuthStatus.unauthenticated, '/transactions/new'),
      AppRoutes.signIn,
    );
    expect(go(AuthStatus.unauthenticated, AppRoutes.signUp), isNull);
    expect(go(AuthStatus.unauthenticated, AppRoutes.resetPassword), isNull);
  });

  test('signed-in users leave auth routes and splash', () {
    expect(go(AuthStatus.authenticated, AppRoutes.signIn), AppRoutes.home);
    expect(go(AuthStatus.authenticated, AppRoutes.splash), AppRoutes.home);
    expect(go(AuthStatus.authenticated, AppRoutes.budgets), isNull);
  });
}
