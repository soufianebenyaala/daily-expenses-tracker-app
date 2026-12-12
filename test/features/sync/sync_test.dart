import 'dart:async';
import 'dart:io';

import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/budgets/data/repositories/local_budget_repository.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_coordinator.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_engine.dart';
import 'package:daily_expenses_tracker/features/sync/domain/entities/sync_snapshot.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_sync_remote.dart';
import '../../helpers/test_database.dart';

Money tnd(String s) => Money.tryParse(s, Currency.tnd)!;

/// One phone: its own database, clock and connection to the server.
class Device {
  Device(this.server, String userId, {AppDatabase? db, DateTime? now})
    : db = db ?? openTestDatabase(),
      user = SessionUser(userId),
      now = now ?? DateTime.utc(2026, 12, 12, 9) {
    remote = server.clientFor(userId);
  }

  final FakeServer server;
  final AppDatabase db;
  final SessionUser user;
  late final FakeSyncRemote remote;
  DateTime now;
  final delays = <Duration>[];

  DateTime _clock() => now;

  late final transactions = LocalTransactionRepository(
    db,
    user,
    clock: _clock,
  );
  late final categories = LocalCategoryRepository(db, user, clock: _clock);
  late final budgets = LocalBudgetRepository(db, user, clock: _clock);
  late final engine = SyncEngine(
    db,
    remote,
    user,
    clock: _clock,
    delay: (d) async => delays.add(d),
    pageSize: 3,
  );

  Future<SyncReport> sync({bool retryFailed = false}) =>
      engine.run(retryFailed: retryFailed);

  Future<Transaction> spend(String amount, {String title = ''}) =>
      transactions.add(
        NewTransaction(
          walletId: 'wa',
          categoryId: foodId,
          amount: tnd(amount),
          type: TransactionType.expense,
          title: title,
          occurredAt: now,
        ),
      );

  Future<List<TransactionRow>> rows() => db.select(db.transactions).get();

  Future<int> pendingCount() async =>
      (await rows()).where((r) => r.syncStatus != SyncStatus.synced).length;
}

void main() {
  late FakeServer server;
  final opened = <AppDatabase>[];

  setUp(() {
    server = FakeServer()
      ..addWallet('wa', userA)
      ..addWallet('wb', userB);
  });
  tearDown(() async {
    for (final db in opened) {
      await db.close();
    }
    opened.clear();
  });

  Future<Device> device(String userId, {AppDatabase? db}) async {
    final d = Device(server, userId, db: db);
    opened.add(d.db);
    await d.db.seedSystemCategories();
    return d;
  }

  test(
    'first sync pulls the wallet; local adds upload and get synced',
    () async {
      final a = await device(userA);
      var report = await a.sync();
      expect(report.pulled, 1);
      final t = await a.spend('12.5', title: 'Lunch');
      expect(await a.pendingCount(), 1);
      report = await a.sync();
      expect(report.uploaded, 1);
      expect(await a.pendingCount(), 0);
      final remote = server.row('transactions', t.id)!;
      expect(remote['amount_minor'], 12500);
      expect(remote['user_id'], userA);
      final local = (await a.rows()).single;
      expect(
        local.serverUpdatedAt!.toUtc(),
        DateTime.parse(remote['updated_at'] as String),
      );
    },
  );

  test('offline create, edit and delete sync after reconnect', () async {
    final a = await device(userA);
    await a.sync();
    final keep = await a.spend('10');
    final drop = await a.spend('3');
    await a.sync();

    // Even with this phone's clock behind the server, edits made after the
    // last sync are kept: the server rows did not change meanwhile.
    a.remote.offline = true;
    final created = await a.spend('7', title: 'Offline');
    await a.transactions.update(keep.copyWith(amount: tnd('11')));
    await a.transactions.delete(drop.id);
    final report = await a.sync();
    expect(report.offline, isTrue);
    expect(await a.pendingCount(), 3);
    // Bounded retries with backoff, then give up for this run.
    expect(a.delays, [const Duration(seconds: 1), const Duration(seconds: 2)]);

    a.remote.offline = false;
    expect((await a.sync()).uploaded, 3);
    expect(await a.pendingCount(), 0);
    expect(server.row('transactions', created.id)!['title'], 'Offline');
    expect(server.row('transactions', keep.id)!['amount_minor'], 11000);
    expect(server.row('transactions', drop.id)!['deleted_at'], isNotNull);
  });

  test('two devices of one user converge', () async {
    final a = await device(userA);
    final b = await device(userA);
    await a.sync();
    final t = await a.spend('20', title: 'Taxi');
    await a.sync();

    await b.sync();
    final onB = await b.transactions.getById(t.id);
    expect(onB!.title, 'Taxi');

    await b.transactions.update(onB.copyWith(title: 'Bus'));
    await b.sync();
    await a.sync();
    expect((await a.transactions.getById(t.id))!.title, 'Bus');

    await a.transactions.delete(t.id);
    await a.sync();
    await b.sync();
    expect(await b.transactions.getById(t.id), isNull);
  });

  test(
    'conflict: the later edit wins on both devices (last write wins)',
    () async {
      final a = await device(userA);
      final b = await device(userA);
      await a.sync();
      final t = await a.spend('20', title: 'Original');
      await a.sync();
      await b.sync();

      // Both edit offline. Server clock is now ~10:00:05; A edits at 10:00:30,
      // B at 10:01:00, and A uploads first.
      a.now = DateTime.utc(2026, 12, 12, 10, 0, 30);
      b.now = DateTime.utc(2026, 12, 12, 10, 1);
      await a.transactions.update(
        (await a.transactions.getById(t.id))!.copyWith(title: 'From A'),
      );
      await b.transactions.update(
        (await b.transactions.getById(t.id))!.copyWith(title: 'From B'),
      );
      server.clock = DateTime.utc(2026, 12, 12, 10, 0, 40);
      await a.sync(); // Server: "From A" at 10:00:41.
      await b.sync(); // B's edit (10:01) is newer: kept and uploaded.
      await a.sync(); // A pulls B's version.
      expect(server.row('transactions', t.id)!['title'], 'From B');
      expect((await a.transactions.getById(t.id))!.title, 'From B');
      expect((await b.transactions.getById(t.id))!.title, 'From B');

      // An older offline edit loses to the newer server version.
      a.now = DateTime.utc(2026, 12, 12, 10, 2);
      await a.transactions.update(
        (await a.transactions.getById(t.id))!.copyWith(title: 'Old edit'),
      );
      server.clock = DateTime.utc(2026, 12, 12, 10, 5);
      await b.transactions.update(
        (await b.transactions.getById(t.id))!.copyWith(title: 'Newer on B'),
      );
      b.now = DateTime.utc(2026, 12, 12, 10, 6);
      await b.sync();
      await a.sync();
      expect((await a.transactions.getById(t.id))!.title, 'Newer on B');
      expect(server.row('transactions', t.id)!['title'], 'Newer on B');
    },
  );

  test('users are isolated', () async {
    final a = await device(userA);
    final b = await device(userB);
    await a.sync();
    await a.spend('5');
    await a.sync();
    final report = await b.sync();
    expect(report.pulled, 1); // Only B's own wallet.
    expect(await b.rows(), isEmpty);

    // A row claiming another user is refused and kept locally as failed.
    await b.db
        .into(b.db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'forged',
            userId: userB,
            walletId: 'wb',
            categoryId: foodId,
            amountMinor: 100,
            currency: 'TND',
            type: 'expense',
            occurredAt: b.now,
            createdAt: b.now,
            updatedAt: b.now,
            syncStatus: const Value(SyncStatus.pendingCreate),
          ),
        );
    server.tables['transactions']!['forged'] = {
      'id': 'forged',
      'user_id': userA,
      'updated_at': '2026-12-12T09:00:00.000Z',
    };
    final r = await b.sync();
    expect(r.refused, 1);
    final row = (await b.rows()).single;
    expect(row.lastSyncError, 'forbidden');
    expect(row.syncAttempts, 1);
  });

  test('pending changes survive an app restart', () async {
    final dir = await Directory.systemTemp.createTemp('sync_restart');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/app.sqlite');
    var a = await device(userA, db: AppDatabase(NativeDatabase(file)));
    await a.sync();
    a.remote.offline = true;
    await a.spend('9');
    await a.db.close();
    opened.remove(a.db);

    a = await device(userA, db: AppDatabase(NativeDatabase(file)));
    expect(await a.pendingCount(), 1);
    expect((await a.sync()).uploaded, 1);
    expect(await a.pendingCount(), 0);
  });

  test('pull pages through many rows without duplicates', () async {
    final a = await device(userA);
    final b = await device(userA);
    await a.sync();
    for (var i = 0; i < 7; i++) {
      await a.spend('${i + 1}');
    }
    await a.sync();
    final report = await b.sync(); // page size 3
    expect(report.pulled, 8); // wallet + 7 transactions
    expect(await b.rows(), hasLength(7));
    expect((await b.sync()).pulled, 0);
  });

  test('refused rows stop after the attempt limit until retried', () async {
    final a = await device(userA);
    await a.sync();
    final t = await a.spend('4');
    // The server no longer has the category type: refuse as invalid.
    server.tables['categories']![foodId]!['type'] = 'income';
    for (var i = 0; i < 5; i++) {
      await a.sync();
    }
    var row = (await a.rows()).single;
    expect(row.syncAttempts, 5);
    expect(row.lastSyncError, 'invalid');
    final before = a.remote.upserts;
    await a.sync();
    expect(a.remote.upserts, before, reason: 'waits for a manual retry');

    server.tables['categories']![foodId]!['type'] = 'expense';
    final report = await a.sync(retryFailed: true);
    expect(report.uploaded, 1);
    row = (await a.rows()).single;
    expect(row.syncStatus, SyncStatus.synced);
    expect(server.row('transactions', t.id), isNotNull);
  });

  test('same month budget created on two devices ends as one', () async {
    final a = await device(userA);
    final b = await device(userA);
    await a.sync();
    await b.sync();
    await a.budgets.saveMonthlyBudget(
      year: 2026,
      month: 12,
      amount: tnd('500'),
    );
    b.now = DateTime.utc(2026, 12, 12, 11);
    await b.budgets.saveMonthlyBudget(
      year: 2026,
      month: 12,
      amount: tnd('700'),
    );
    await a.sync();
    await b.sync(); // B's budget is newer: moves onto the server id.
    await a.sync();
    final serverBudgets = server.tables['budgets']!.values
        .where((r) => r['deleted_at'] == null)
        .toList();
    expect(serverBudgets, hasLength(1));
    expect(serverBudgets.single['amount_minor'], 700000);
    for (final d in [a, b]) {
      final rows = await (d.db.select(
        d.db.budgets,
      )..where((r) => r.deletedAt.isNull())).get();
      expect(rows, hasLength(1));
      expect(rows.single.amountMinor, 700000);
    }
  });

  test('same custom category on two devices is merged', () async {
    final a = await device(userA);
    final b = await device(userA);
    await a.sync();
    await b.sync();
    const draft = CategoryDraft(
      name: 'Pets',
      type: TransactionType.expense,
      icon: 'pets',
      color: '#81C784',
    );
    final onA = await a.categories.create(draft);
    final onB = await b.categories.create(draft);
    await b.transactions.add(
      NewTransaction(
        walletId: 'wa',
        categoryId: onB.id,
        amount: tnd('15'),
        type: TransactionType.expense,
        occurredAt: b.now,
      ),
    );
    await a.sync();
    await b.sync();
    final bCats = await b.categories.watchCategories().first;
    expect(bCats.where((c) => c.name == 'Pets').map((c) => c.id), [onA.id]);
    final tx = (await b.rows()).single;
    expect(tx.categoryId, onA.id);
    expect(server.row('transactions', tx.id)!['category_id'], onA.id);
  });

  group('SyncCoordinator', () {
    test('never runs two syncs at once and syncs on reconnect', () async {
      final a = await device(userA);
      final status = AuthStatusNotifier(AuthStatus.authenticated);
      final online = StreamController<bool>();
      var running = 0;
      var maxRunning = 0;
      var runs = 0;
      final gate = Completer<void>();
      final engine = _CountingEngine(
        a,
        onRun: () async {
          runs++;
          running++;
          if (running > maxRunning) maxRunning = running;
          if (runs == 1) await gate.future;
          running--;
        },
      );
      final coordinator = SyncCoordinator(
        engine: engine,
        db: a.db,
        user: a.user,
        authStatus: status,
        connectivity: online.stream,
        changeDebounce: const Duration(milliseconds: 10),
      )..start();
      addTearDown(() async {
        await coordinator.dispose();
        await online.close();
        status.dispose();
      });
      await Future<void>.delayed(Duration.zero);
      final first = coordinator.syncNow();
      final second = coordinator.syncNow();
      gate.complete();
      await first;
      await second;
      expect(maxRunning, 1);
      expect(runs, 2, reason: 'sign-in run plus one follow-up');
      expect(coordinator.current.outcome, SyncOutcome.success);

      online.add(false);
      await Future<void>.delayed(Duration.zero);
      online.add(true);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(runs, 3);

      // A local change triggers a debounced upload.
      await a.spend('1');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(runs, 4);
      expect(coordinator.current.pending, 0);
      expect(coordinator.current.isFullySynced, isTrue);
    });

    test('offline run reports offline and keeps pending count', () async {
      final a = await device(userA);
      await insertWallet(a.db, id: 'wa', userId: userA);
      a.remote.offline = true;
      final status = AuthStatusNotifier(AuthStatus.authenticated);
      final coordinator = SyncCoordinator(
        engine: a.engine,
        db: a.db,
        user: a.user,
        authStatus: status,
        connectivity: const Stream.empty(),
        changeDebounce: const Duration(hours: 1),
      )..start();
      addTearDown(() async {
        await coordinator.dispose();
        status.dispose();
      });
      await a.spend('2');
      await coordinator.syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(coordinator.current.outcome, SyncOutcome.offline);
      expect(coordinator.current.pending, 1);
      expect(coordinator.current.isFullySynced, isFalse);

      status.value = AuthStatus.unauthenticated;
      expect(coordinator.current, const SyncSnapshot());
    });
  });
}

class _CountingEngine extends SyncEngine {
  _CountingEngine(Device d, {required this.onRun})
    : super(d.db, d.remote, d.user, delay: (_) async {});

  final Future<void> Function() onRun;

  @override
  Future<SyncReport> run({bool retryFailed = false}) async {
    await onRun();
    return super.run(retryFailed: retryFailed);
  }
}
