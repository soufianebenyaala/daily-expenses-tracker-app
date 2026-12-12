import 'dart:async';

import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_failure.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/user_data_repository.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/domain/repositories/preferences_repository.dart';
import 'package:daily_expenses_tracker/features/settings/domain/usecases/preferences_usecases.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:daily_expenses_tracker/features/sync/domain/entities/sync_snapshot.dart';
import 'package:daily_expenses_tracker/features/sync/domain/repositories/sync_controller.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, SupabaseClient;

class MockAuthRepository extends Mock implements AuthRepository {}

class MockUserDataRepository extends Mock implements UserDataRepository {}

AppConfig testConfig() => AppConfig.fromValues(
  environment: 'development',
  supabaseUrl: 'https://abc.supabase.co',
  supabasePublishableKey: 'sb_publishable_abc',
);

/// A real client that is never used for network calls in tests.
SupabaseClient offlineSupabaseClient() => SupabaseClient(
  'https://abc.supabase.co',
  'sb_publishable_abc',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

const testUser = AuthUser(
  id: 'aaaaaaaa-0000-0000-0000-000000000001',
  email: 'a@test.dev',
);

/// Auth repository whose session and change stream tests control.
class FakeAuthRepository implements AuthRepository {
  final controller = StreamController<AuthChange>.broadcast();

  @override
  AuthUser? currentUser;

  @override
  Stream<AuthChange> get changes => controller.stream;

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    String? language,
  }) async => SignUpResult.confirmationRequired;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    currentUser = testUser;
    controller.add(const AuthChange(user: testUser));
    return testUser;
  }

  @override
  Future<void> signOut() async {
    currentUser = null;
    controller.add(const AuthChange());
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> updatePassword(String newPassword) async {}

  int deleteCalls = 0;
  AuthFailure? deleteError;

  @override
  Future<void> deleteAccount() async {
    deleteCalls++;
    if (deleteError case final e?) throw e;
    currentUser = null;
  }
}

/// Sync controller that never touches the network.
class FakeSyncController implements SyncController {
  FakeSyncController([this.current = const SyncSnapshot()]);

  @override
  SyncSnapshot current;
  // ignore: close_sinks
  final _controller = StreamController<SyncSnapshot>.broadcast(sync: true);
  int syncCalls = 0;
  bool? lastRetryFailed;

  void push(SyncSnapshot s) {
    current = s;
    _controller.add(s);
  }

  @override
  Stream<SyncSnapshot> watch() {
    late StreamSubscription<SyncSnapshot> sub;
    // Synchronous so pushes reach listeners within the same pump.
    // ignore: close_sinks
    late final StreamController<SyncSnapshot> out;
    out = StreamController<SyncSnapshot>(
      sync: true,
      onListen: () {
        out.add(current);
        sub = _controller.stream.listen(out.add);
      },
      onCancel: () => sub.cancel(),
    );
    return out.stream;
  }

  @override
  Future<void> syncNow({bool retryFailed = false}) async {
    syncCalls++;
    lastRetryFailed = retryFailed;
  }
}

/// In-memory preferences for widget tests.
class FakePreferencesRepository implements PreferencesRepository {
  FakePreferencesRepository({this.hasEntries = false});

  bool hasEntries;
  String? walletCurrency;
  // ignore: close_sinks
  final _prefs = StreamController<UserPreferences?>.broadcast(sync: true);
  UserPreferences current = const UserPreferences();

  @override
  Stream<UserPreferences?> watch(String userId) {
    // A plain controller, not async*: cancelling a generator from
    // runAsync never completes in fake async.
    late StreamSubscription<UserPreferences?> sub;
    // ignore: close_sinks
    late final StreamController<UserPreferences?> out;
    out = StreamController<UserPreferences?>(
      sync: true,
      onListen: () {
        out.add(current);
        sub = _prefs.stream.listen(out.add);
      },
      onCancel: () => sub.cancel(),
    );
    return out.stream;
  }

  @override
  Future<void> save(UserPreferences preferences) async {
    current = preferences;
    _prefs.add(preferences);
  }

  @override
  Future<bool> defaultWalletHasEntries() async => hasEntries;

  @override
  Future<void> setDefaultWalletCurrency(String code) async =>
      walletCurrency = code;
}

SettingsCubit fakeSettingsCubit([PreferencesRepository? repository]) {
  final repo = repository ?? FakePreferencesRepository();
  return SettingsCubit(
    watch: WatchPreferences(repo),
    save: SavePreferences(repo),
    changeCurrency: ChangeCurrency(repo),
    userIds: const Stream.empty(),
    initialUserId: 'user-a',
  );
}
