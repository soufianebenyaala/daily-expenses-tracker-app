import 'package:daily_expenses_tracker/app/router/app_router.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/features/budgets/data/repositories/local_budget_repository.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/data/repositories/local_dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/data/repositories/local_wallet_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/repositories/wallet_repository.dart';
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

  // 2. External clients: Supabase (T21).

  // 3. Local database. Opened lazily on first use.
  getIt.registerLazySingleton<AppDatabase>(
    AppDatabase.new,
    dispose: (db) => db.close(),
  );

  // 4-5. Session scope and repositories (local-first, ADR 0001).
  getIt
    ..registerSingleton<SessionUser>(SessionUser())
    ..registerSingleton<CurrentUser>(getIt<SessionUser>())
    ..registerLazySingleton<TransactionRepository>(
      () => LocalTransactionRepository(getIt(), getIt()),
    )
    ..registerLazySingleton<CategoryRepository>(
      () => LocalCategoryRepository(getIt(), getIt()),
    )
    ..registerLazySingleton<WalletRepository>(
      () => LocalWalletRepository(getIt(), getIt()),
    )
    ..registerLazySingleton<BudgetRepository>(
      () => LocalBudgetRepository(getIt(), getIt()),
    )
    ..registerLazySingleton<DashboardRepository>(
      () => LocalDashboardRepository(getIt(), getIt()),
    );

  // 6-7. Use cases and blocs: added with their features.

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
