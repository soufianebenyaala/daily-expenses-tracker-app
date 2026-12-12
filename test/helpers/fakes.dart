import 'dart:async';

import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/user_data_repository.dart';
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
