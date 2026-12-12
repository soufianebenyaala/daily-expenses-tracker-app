import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/dashboard/data/repositories/local_dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_engine.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_sync_remote.dart';
import '../helpers/test_database.dart';

Money tnd(String s) => Money.tryParse(s, Currency.tnd)!;

class Phone {
  Phone(FakeServer server, String userId)
    : db = openTestDatabase(),
      user = SessionUser(userId) {
    remote = server.clientFor(userId);
  }

  final AppDatabase db;
  final SessionUser user;
  late final FakeSyncRemote remote;
  late final transactions = LocalTransactionRepository(db, user);
  late final dashboard = LocalDashboardRepository(db, user);
  late final engine = SyncEngine(db, remote, user, delay: (_) async {});

  Future<void> open() => db.seedSystemCategories();
  Future<SyncReport> sync() => engine.run();
  Future<Money> balance() => dashboard.watchWalletBalance('wa').first;
}

/// T70 acceptance flow, in process against a simulated Supabase:
/// sign up -> add expense -> dashboard -> edit -> delete -> offline ->
/// reconnect -> second device. The same flow on real Android and iOS
/// devices is a manual release check (docs/RELEASE.md).
void main() {
  test('full flow without silent data loss', () async {
    final server = FakeServer()
      // Sign-up: the server trigger creates the profile and Cash wallet.
      ..addProfile(userA)
      ..addWallet('wa', userA);
    final phone = Phone(server, userA);
    final tablet = Phone(server, userA);
    addTearDown(phone.db.close);
    addTearDown(tablet.db.close);
    await phone.open();
    await tablet.open();

    // First sign-in pulls profile and wallet.
    expect((await phone.sync()).pulled, 2);

    // Add an expense: saved locally and visible on the dashboard at once.
    final lunch = await phone.transactions.add(
      NewTransaction(
        walletId: 'wa',
        categoryId: foodId,
        amount: tnd('12.500'),
        type: TransactionType.expense,
        title: 'Lunch',
        occurredAt: DateTime.now().toUtc(),
      ),
    );
    expect(await phone.balance(), tnd('-12.500'));
    expect((await phone.sync()).uploaded, 1);

    // Edit and delete.
    await phone.transactions.update(lunch.copyWith(amount: tnd('13.250')));
    final taxi = await phone.transactions.add(
      NewTransaction(
        walletId: 'wa',
        categoryId: transportId,
        amount: tnd('7.000'),
        type: TransactionType.expense,
        occurredAt: DateTime.now().toUtc(),
      ),
    );
    await phone.transactions.delete(taxi.id);
    expect(await phone.balance(), tnd('-13.250'));

    // Offline: changes keep working locally and wait.
    phone.remote.offline = true;
    final salary = await phone.transactions.add(
      NewTransaction(
        walletId: 'wa',
        categoryId: salaryId,
        amount: tnd('1500'),
        type: TransactionType.income,
        occurredAt: DateTime.now().toUtc(),
      ),
    );
    expect((await phone.sync()).offline, isTrue);
    expect(await phone.balance(), tnd('1486.750'));

    // Reconnect: everything uploads.
    phone.remote.offline = false;
    final report = await phone.sync();
    expect(report.offline, isFalse);
    expect(report.refused, 0);
    final pending = (await phone.db.select(phone.db.transactions).get()).where(
      (t) => t.syncStatus != SyncStatus.synced,
    );
    expect(pending, isEmpty);

    // Second device sees exactly the same data.
    await tablet.sync();
    expect(await tablet.balance(), tnd('1486.750'));
    expect(
      (await tablet.transactions.getById(lunch.id))!.amount,
      tnd('13.250'),
    );
    expect(await tablet.transactions.getById(taxi.id), isNull);
    expect(await tablet.transactions.getById(salary.id), isNotNull);

    // No silent data loss: every row on the phone matches the server.
    final rows = await phone.db.select(phone.db.transactions).get();
    for (final r in rows) {
      final remote = server.row('transactions', r.id)!;
      expect(remote['amount_minor'], r.amountMinor, reason: r.id);
      expect(remote['deleted_at'] == null, r.deletedAt == null, reason: r.id);
    }
  });
}
