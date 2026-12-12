import 'dart:io';

import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/database/seed_data.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('fresh install creates the current schema', () async {
    // Compares the live schema with what the table definitions expect.
    await db.validateDatabaseSchema();
  });

  test('fresh install seeds system categories once', () async {
    await db.seedSystemCategories(); // second run is a no-op
    final rows = await db.select(db.categories).get();
    expect(rows, hasLength(systemCategories.length));
    expect(rows.every((c) => c.userId == null && c.isDefault), isTrue);
  });

  test('foreign keys are enforced', () async {
    final now = DateTime.utc(2026, 12, 12);
    await expectLater(
      db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 't1',
              userId: 'u1',
              walletId: 'missing-wallet',
              categoryId: systemCategories.first.id,
              amountMinor: 1000,
              currency: 'TND',
              type: 'expense',
              occurredAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('amounts must be positive integers', () async {
    final now = DateTime.utc(2026, 12, 12);
    await db
        .into(db.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'w1',
            userId: 'u1',
            name: 'Cash',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await expectLater(
      db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 't1',
              userId: 'u1',
              walletId: 'w1',
              categoryId: systemCategories.first.id,
              amountMinor: 0,
              currency: 'TND',
              type: 'expense',
              occurredAt: now,
              createdAt: now,
              updatedAt: now,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('data survives closing and reopening the database file', () async {
    // Uses a temporary file instead of memory to simulate an app restart.
    final file = await _tempFile();
    final first = AppDatabase(NativeDatabase(file));
    final now = DateTime.utc(2026, 12, 12);
    await first
        .into(first.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'w1',
            userId: 'u1',
            name: 'Cash',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    final wallets = await second.select(second.wallets).get();
    expect(wallets.single.name, 'Cash');
    await second.close();
  });

  test('clearUserData removes only that user and keeps system rows', () async {
    final now = DateTime.utc(2026, 12, 12);
    for (final u in ['u1', 'u2']) {
      await db
          .into(db.wallets)
          .insert(
            WalletsCompanion.insert(
              id: 'w-$u',
              userId: u,
              name: 'Cash',
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
    await db.clearUserData('u1');
    final wallets = await db.select(db.wallets).get();
    expect(wallets.map((w) => w.userId), ['u2']);
    expect(
      await db.select(db.categories).get(),
      hasLength(systemCategories.length),
    );
  });
}

Future<File> _tempFile() async {
  final dir = await Directory.systemTemp.createTemp('drift_test');
  return File('${dir.path}/db.sqlite');
}
