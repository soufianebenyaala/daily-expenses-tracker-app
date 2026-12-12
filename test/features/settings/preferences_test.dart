import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/settings/data/repositories/local_preferences_repository.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/domain/usecases/preferences_usecases.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_engine.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_sync_remote.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late LocalPreferencesRepository repo;
  final user = SessionUser(userA);

  Future<void> addDefaultWallet(AppDatabase db) => db
      .into(db.wallets)
      .insert(
        WalletsCompanion.insert(
          id: 'wa',
          userId: userA,
          name: 'Cash',
          isDefault: const Value(true),
          createdAt: testNow,
          updatedAt: testNow,
          syncStatus: const Value(SyncStatus.synced),
        ),
      );

  setUp(() async {
    db = openTestDatabase();
    await db.seedSystemCategories();
    await addDefaultWallet(db);
    repo = LocalPreferencesRepository(db, user, clock: () => testNow);
  });
  tearDown(() => db.close());

  test('week starts on the chosen day', () {
    final friday = DateTime(2026, 12, 11);
    expect(startOfWeek(friday, DateTime.monday), DateTime(2026, 12, 7));
    expect(startOfWeek(friday, DateTime.sunday), DateTime(2026, 12, 6));
    expect(startOfWeek(friday, DateTime.saturday), DateTime(2026, 12, 5));
    expect(
      startOfWeek(DateTime(2026, 12, 5), DateTime.saturday),
      DateTime(2026, 12, 5),
    );
  });

  test(
    'saved preferences persist in the profile and are marked for sync',
    () async {
      expect(await repo.watch(userA).first, isNull);
      const prefs = UserPreferences(
        language: AppLanguage.ar,
        theme: ThemePreference.dark,
        firstDayOfWeek: DateTime.sunday,
      );
      await repo.save(prefs);
      expect(await repo.watch(userA).first, prefs);
      final row = await db.select(db.profiles).getSingle();
      expect(row.syncStatus, SyncStatus.pendingUpdate);
      expect(row.language, 'ar');

      // A new repository on the same database (an app restart) reads it back.
      final again = LocalPreferencesRepository(db, user);
      expect(await again.watch(userA).first, prefs);
    },
  );

  test(
    'currency change moves an empty wallet, never converts amounts',
    () async {
      final change = ChangeCurrency(repo);
      expect(await change.preview(), CurrencyChangeEffect.walletFollows);
      expect(
        await change(const UserPreferences(), Currency.of('EUR')),
        CurrencyChangeEffect.walletFollows,
      );
      var wallet = await db.select(db.wallets).getSingle();
      expect(wallet.currency, 'EUR');
      expect(wallet.syncStatus, SyncStatus.pendingUpdate);

      await LocalTransactionRepository(db, user, clock: () => testNow).add(
        NewTransaction(
          walletId: 'wa',
          categoryId: foodId,
          amount: Money(1250, Currency.of('EUR')),
          type: TransactionType.expense,
          occurredAt: testNow,
        ),
      );
      expect(await change.preview(), CurrencyChangeEffect.walletKeepsCurrency);
      expect(
        await change(
          const UserPreferences(currency: Currency('EUR', 2)),
          Currency.tnd,
        ),
        CurrencyChangeEffect.walletKeepsCurrency,
      );
      wallet = await db.select(db.wallets).getSingle();
      expect(wallet.currency, 'EUR');
      final tx = await db.select(db.transactions).getSingle();
      expect(tx.amountMinor, 1250);
      expect(tx.currency, 'EUR');
      expect((await repo.watch(userA).first)!.currency, Currency.tnd);
      expect(() => repo.setDefaultWalletCurrency('USD'), throwsStateError);
    },
  );

  test('preferences sync to the server and reach another device', () async {
    final server = FakeServer()
      ..addProfile(userA)
      ..addProfile(userB)
      ..addWallet('wa', userA);
    final engineA = SyncEngine(
      db,
      server.clientFor(userA),
      user,
      clock: () => testNow,
      delay: (_) async {},
    );
    await engineA.run();
    expect((await repo.watch(userA).first)!.language, AppLanguage.en);

    await repo.save(const UserPreferences(language: AppLanguage.fr));
    final report = await engineA.run();
    expect(report.uploaded, 1);
    expect(server.row('profiles', userA)!['language'], 'fr');
    expect(server.row('profiles', userB)!['language'], 'en');
    expect(
      (await db.select(db.profiles).getSingle()).syncStatus,
      SyncStatus.synced,
    );

    final other = openTestDatabase();
    addTearDown(other.close);
    await SyncEngine(
      other,
      server.clientFor(userA),
      SessionUser(userA),
      clock: () => testNow,
      delay: (_) async {},
    ).run();
    final onOther = await LocalPreferencesRepository(
      other,
      SessionUser(userA),
    ).watch(userA).first;
    expect(onOther!.language, AppLanguage.fr);
  });
}
