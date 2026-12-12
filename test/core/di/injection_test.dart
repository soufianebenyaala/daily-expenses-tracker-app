import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  final config = AppConfig.fromValues(
    environment: 'development',
    supabaseUrl: 'https://abc.supabase.co',
    supabasePublishableKey: 'sb_publishable_abc',
  );

  tearDown(resetDependencies);

  test('registers configuration, auth status and router', () async {
    await configureDependencies(config);
    expect(getIt<AppConfig>(), same(config));
    expect(getIt<AuthStatusNotifier>().value, AuthStatus.unauthenticated);
    expect(getIt<GoRouter>(), isA<GoRouter>());
  });

  test('overrides replace default registrations', () async {
    final fake = AuthStatusNotifier(AuthStatus.authenticated);
    await configureDependencies(
      config,
      overrides: (g) => g.registerSingleton<AuthStatusNotifier>(fake),
    );
    expect(getIt<AuthStatusNotifier>(), same(fake));
  });

  test('reset allows configuring again', () async {
    await configureDependencies(config);
    await resetDependencies();
    await configureDependencies(config);
    expect(getIt.isRegistered<AppConfig>(), isTrue);
  });
}
