import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fakes.dart';

void main() {
  final config = testConfig();
  // The real database would need device storage; use an in-memory one.
  Future<void> configure({void Function(GetIt)? overrides}) =>
      configureDependencies(
        config,
        supabaseClient: offlineSupabaseClient(),
        overrides: (g) {
          g.registerSingleton<AppDatabase>(
            AppDatabase(NativeDatabase.memory()),
            dispose: (db) => db.close(),
          );
          overrides?.call(g);
        },
      );

  tearDown(resetDependencies);

  test('registers configuration, repositories, auth and router', () async {
    await configure();
    expect(getIt<AppConfig>(), same(config));
    expect(getIt<AuthStatusNotifier>().value, AuthStatus.unknown);
    expect(getIt<AuthRepository>(), isNotNull);
    expect(getIt<TransactionRepository>(), isNotNull);
    expect(getIt<AuthBloc>(), isNotNull);
    expect(getIt<GoRouter>(), isA<GoRouter>());
  });

  test('overrides replace default registrations', () async {
    final fake = AuthStatusNotifier(AuthStatus.authenticated);
    await configure(
      overrides: (g) => g.registerSingleton<AuthStatusNotifier>(fake),
    );
    expect(getIt<AuthStatusNotifier>(), same(fake));
  });

  test('reset allows configuring again', () async {
    await configure();
    await resetDependencies();
    await configure();
    expect(getIt.isRegistered<AppConfig>(), isTrue);
  });
}
