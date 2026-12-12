import 'package:daily_expenses_tracker/app/router/app_router.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/network/connectivity.dart';
import 'package:daily_expenses_tracker/core/network/supabase_initializer.dart';
import 'package:daily_expenses_tracker/features/auth/data/datasources/user_remote_data_source.dart';
import 'package:daily_expenses_tracker/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/data/repositories/user_data_repository_impl.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/user_data_repository.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/features/budgets/data/repositories/local_budget_repository.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/repositories/budget_repository.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/data/repositories/local_dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/settings/data/repositories/local_preferences_repository.dart';
import 'package:daily_expenses_tracker/features/settings/domain/repositories/preferences_repository.dart';
import 'package:daily_expenses_tracker/features/settings/domain/usecases/preferences_usecases.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:daily_expenses_tracker/features/sync/data/datasources/sync_remote_data_source.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_coordinator.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_engine.dart';
import 'package:daily_expenses_tracker/features/sync/domain/repositories/sync_controller.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/data/repositories/local_wallet_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/repositories/wallet_repository.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service locator. Only `core/di` and the app layer read from it directly;
/// features receive dependencies through constructors (ADR 0001).
final GetIt getIt = GetIt.instance;

/// Registers every dependency in a fixed order:
/// 1. configuration, 2. external clients, 3. database, 4. data sources,
/// 5. repositories, 6. blocs, 7. app/router.
///
/// [supabaseClient] skips `Supabase.initialize` (tests pass a client that
/// never touches the network). Tests can also call [resetDependencies] and
/// register fakes, or pass [overrides] to replace registrations.
Future<void> configureDependencies(
  AppConfig config, {
  SupabaseClient? supabaseClient,
  void Function(GetIt getIt)? overrides,
}) async {
  // 1. Configuration
  getIt.registerSingleton<AppConfig>(config);

  // 2. External clients (T21): Supabase is initialized exactly once here.
  getIt.registerSingleton<SupabaseClient>(
    supabaseClient ?? await initializeSupabase(config),
  );

  // 3. Local database, opened lazily on first use.
  getIt.registerLazySingleton<AppDatabase>(
    AppDatabase.new,
    dispose: (db) => db.close(),
  );

  // 4. Data sources and session scope
  getIt
    ..registerSingleton<SessionUser>(SessionUser())
    ..registerSingleton<CurrentUser>(getIt<SessionUser>())
    ..registerLazySingleton<UserRemoteDataSource>(
      () => UserRemoteDataSource(getIt()),
    );

  // 5. Repositories (local-first, ADR 0001)
  getIt
    ..registerLazySingleton<AuthRepository>(
      () => SupabaseAuthRepository(
        getIt<SupabaseClient>().auth,
        deleteAccountRpc: () =>
            getIt<SupabaseClient>().rpc<void>('delete_my_account'),
      ),
    )
    ..registerLazySingleton<UserDataRepository>(
      () => UserDataRepositoryImpl(getIt(), getIt()),
    )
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
    )
    ..registerLazySingleton<PreferencesRepository>(
      () => LocalPreferencesRepository(getIt(), getIt()),
    );

  // 6-7. App-wide blocs, auth status and router
  getIt
    ..registerSingleton<AuthStatusNotifier>(
      AuthStatusNotifier(),
      dispose: (n) => n.dispose(),
    )
    ..registerLazySingleton<AuthBloc>(
      () => AuthBloc(
        authRepository: getIt(),
        userData: getIt(),
        sessionUser: getIt(),
        statusNotifier: getIt(),
      ),
      dispose: (b) => b.close(),
    )
    ..registerLazySingleton<SettingsCubit>(
      () => SettingsCubit(
        watch: WatchPreferences(getIt()),
        save: SavePreferences(getIt()),
        changeCurrency: ChangeCurrency(getIt()),
        userIds: getIt<AuthBloc>().stream.map((s) => s.user?.id),
        initialUserId: getIt<AuthBloc>().state.user?.id,
      ),
      dispose: (c) => c.close(),
    )
    // Sync (T52-T58): local-first, uploads and pulls in the background.
    ..registerLazySingleton<ConnectivitySource>(PlatformConnectivitySource.new)
    ..registerLazySingleton<SyncRemoteDataSource>(
      () => SupabaseSyncRemoteDataSource(getIt()),
    )
    ..registerLazySingleton<SyncEngine>(
      () => SyncEngine(getIt(), getIt(), getIt<SessionUser>()),
    )
    ..registerLazySingleton<SyncCoordinator>(
      () => SyncCoordinator(
        engine: getIt(),
        db: getIt(),
        user: getIt<SessionUser>(),
        authStatus: getIt(),
        connectivity: getIt<ConnectivitySource>().watch(),
      ),
      dispose: (c) => c.dispose(),
    )
    ..registerLazySingleton<SyncController>(getIt.call<SyncCoordinator>)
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
