import 'package:daily_expenses_tracker/app/router/app_router.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

/// Service locator. Only `core/di` and the app root read from it directly;
/// features receive dependencies through constructors (ADR 0001).
final GetIt getIt = GetIt.instance;

/// Registers every dependency in a fixed order:
/// 1. configuration, 2. external clients (Supabase, T21), 3. database (T17),
/// 4. data sources, 5. repositories, 6. use cases, 7. blocs, 8. app/router.
///
/// Tests call [resetDependencies] and then register fakes, or pass
/// [overrides] to replace registrations after the defaults are in place.
Future<void> configureDependencies(
  AppConfig config, {
  void Function(GetIt getIt)? overrides,
}) async {
  // 1. Configuration
  getIt.registerSingleton<AppConfig>(config);

  // 2-7. Added by later tasks (Supabase client, Drift database, data sources,
  // repositories, use cases, blocs).

  // 8. App-level services
  getIt
    ..registerSingleton<AuthStatusNotifier>(
      // Driven by the AuthBloc from T23. Until then, users are signed out.
      AuthStatusNotifier(AuthStatus.unauthenticated),
      dispose: (n) => n.dispose(),
    )
    ..registerLazySingleton<GoRouter>(
      () => createAppRouter(authStatus: getIt<AuthStatusNotifier>()),
      dispose: (r) => r.dispose(),
    );

  if (overrides != null) {
    getIt.allowReassignment = true;
    overrides(getIt);
    getIt.allowReassignment = false;
  }
}

/// Clears all registrations (used by tests and hot restart).
Future<void> resetDependencies() => getIt.reset();
