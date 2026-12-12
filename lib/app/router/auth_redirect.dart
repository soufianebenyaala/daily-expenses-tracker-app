import 'package:daily_expenses_tracker/app/router/app_routes.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';

/// Pure redirect rule, kept separate from GoRouter so it can be unit tested.
///
/// - While the session is being restored, show the splash screen.
/// - Signed-out users can only open public (auth) routes.
/// - Signed-in users are sent away from auth routes and the splash screen.
/// - After opening a reset link, only the new-password screen is allowed.
String? authRedirect({required AuthStatus status, required String location}) {
  final isPublic = AppRoutes.publicRoutes.contains(location);
  final isSplash = location == AppRoutes.splash;

  switch (status) {
    case AuthStatus.unknown:
      return isSplash ? null : AppRoutes.splash;
    case AuthStatus.unauthenticated:
      return isPublic ? null : AppRoutes.signIn;
    case AuthStatus.authenticated:
      final onRecovery = location == AppRoutes.updatePassword;
      return (isPublic || isSplash || onRecovery) ? AppRoutes.home : null;
    case AuthStatus.passwordRecovery:
      return location == AppRoutes.updatePassword
          ? null
          : AppRoutes.updatePassword;
  }
}
