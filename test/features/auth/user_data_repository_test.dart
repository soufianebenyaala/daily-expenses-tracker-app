import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/features/auth/data/datasources/user_remote_data_source.dart';
import 'package:daily_expenses_tracker/features/auth/data/repositories/user_data_repository_impl.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/test_database.dart';

class MockRemote extends Mock implements UserRemoteDataSource {}

void main() {
  late AppDatabase db;
  late MockRemote remote;
  late UserDataRepositoryImpl repo;

  final profile = <String, dynamic>{
    'id': userA,
    'display_name': null,
    'preferred_currency': 'TND',
    'language': 'fr',
    'theme': 'system',
    'first_day_of_week': 1,
    'created_at': '2026-12-12T10:00:00+00:00',
    'updated_at': '2026-12-12T10:00:00+00:00',
  };
  Map<String, dynamic> wallet({String name = 'Cash'}) => {
    'id': 'w-default',
    'user_id': userA,
    'name': name,
    'currency': 'TND',
    'opening_balance_minor': 0,
    'is_default': true,
    'created_at': '2026-12-12T10:00:00+00:00',
    'updated_at': '2026-12-12T10:00:00+00:00',
    'archived_at': null,
  };

  setUp(() {
    db = openTestDatabase();
    remote = MockRemote();
    repo = UserDataRepositoryImpl(db, remote);
    when(() => remote.ensureDefaults()).thenAnswer((_) async {});
    when(() => remote.fetchProfile(userA)).thenAnswer((_) async => profile);
    when(() => remote.fetchWallets(userA)).thenAnswer((_) async => [wallet()]);
  });
  tearDown(() => db.close());

  test(
    'initialize caches profile and one default wallet, idempotently',
    () async {
      await repo.initialize(userA);
      await repo.initialize(userA);
      verify(() => remote.ensureDefaults()).called(2);
      final wallets = await db.select(db.wallets).get();
      expect(wallets, hasLength(1));
      expect(wallets.single.isDefault, isTrue);
      expect(wallets.single.syncStatus, SyncStatus.synced);
      final p = await db.select(db.profiles).getSingle();
      expect(p.language, 'fr');
    },
  );

  test('server data never overwrites unsynced local edits', () async {
    await repo.initialize(userA);
    await (db.update(db.wallets)..where((w) => w.id.equals('w-default'))).write(
      const WalletsCompanion(
        name: Value('Pocket'),
        syncStatus: Value(SyncStatus.pendingUpdate),
      ),
    );
    when(
      () => remote.fetchWallets(userA),
    ).thenAnswer((_) async => [wallet(name: 'Server')]);
    await repo.initialize(userA);
    expect((await db.select(db.wallets).getSingle()).name, 'Pocket');
    expect(await repo.pendingChangeCount(userA), 1);
  });

  test('clearLocalData removes the user cache', () async {
    await repo.initialize(userA);
    await repo.clearLocalData(userA);
    expect(await db.select(db.wallets).get(), isEmpty);
    expect(await db.select(db.profiles).get(), isEmpty);
    expect(await repo.pendingChangeCount(userA), 0);
  });
}
