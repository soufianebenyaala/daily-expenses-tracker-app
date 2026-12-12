import 'package:daily_expenses_tracker/app/router/app_routes.dart';
import 'package:daily_expenses_tracker/app/router/auth_redirect.dart';
import 'package:daily_expenses_tracker/app/shell/app_shell.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/reset_password.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_in.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_up.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/update_password.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_cubits.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/reset_password_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/sign_in_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/sign_up_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/splash_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/update_password_page.dart';
import 'package:daily_expenses_tracker/features/budgets/presentation/pages/budgets_page.dart';
import 'package:daily_expenses_tracker/features/dashboard/presentation/pages/home_page.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/pages/settings_page.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/pages/statistics_page.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/pages/transaction_form_page.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/pages/transactions_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the app router. Refreshes redirects whenever [authStatus] changes.
GoRouter createAppRouter({
  required AuthStatusNotifier authStatus,
  String initialLocation = AppRoutes.home,
}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    refreshListenable: authStatus,
    redirect: (context, state) => authRedirect(
      status: authStatus.value,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(
        path: '/',
        redirect: (_, _) => AppRoutes.home,
      ),
      GoRoute(
        path: AppRoutes.splash,
        name: AppRouteNames.splash,
        builder: (_, _) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        name: AppRouteNames.signIn,
        builder: (_, _) => BlocProvider(
          create: (_) => SignInCubit(SignIn(getIt())),
          child: const SignInPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        name: AppRouteNames.signUp,
        builder: (_, _) => BlocProvider(
          create: (_) => SignUpCubit(SignUp(getIt())),
          child: const SignUpPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        name: AppRouteNames.resetPassword,
        builder: (_, _) => BlocProvider(
          create: (_) => ResetPasswordCubit(ResetPassword(getIt())),
          child: const ResetPasswordPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.updatePassword,
        name: AppRouteNames.updatePassword,
        builder: (_, _) => BlocProvider(
          create: (_) => UpdatePasswordCubit(UpdatePassword(getIt())),
          child: const UpdatePasswordPage(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: AppRouteNames.home,
                builder: (_, _) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transactions,
                name: AppRouteNames.transactions,
                builder: (_, _) => const TransactionsPage(),
                routes: [
                  // Full-screen forms above the tab bar.
                  GoRoute(
                    path: AppRoutes.newTransaction,
                    name: AppRouteNames.newTransaction,
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const TransactionFormPage(),
                  ),
                  GoRoute(
                    path: AppRoutes.editTransaction,
                    name: AppRouteNames.editTransaction,
                    parentNavigatorKey: rootKey,
                    builder: (_, state) => TransactionFormPage(
                      transactionId: state.pathParameters['id'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.statistics,
                name: AppRouteNames.statistics,
                builder: (_, _) => const StatisticsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.budgets,
                name: AppRouteNames.budgets,
                builder: (_, _) => const BudgetsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                name: AppRouteNames.settings,
                builder: (_, _) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
