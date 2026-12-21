// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // v1 -> v2 adds wallets.is_default and marks each user's oldest active
  // wallet as default. Existing rows must survive unchanged.
  test('migration from v1 to v2 preserves data and picks defaults', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch
          ..customStatement(
            'INSERT INTO wallets (id, user_id, name, currency, '
            'opening_balance_minor, created_at, updated_at, archived_at, '
            'sync_status, local_updated_at) VALUES '
            "('w-old', 'u1', 'Cash', 'TND', 5000, 100, 100, NULL, 3, 100), "
            "('w-new', 'u1', 'Bank', 'TND', 0, 200, 200, NULL, 3, 200), "
            "('w-archived', 'u2', 'Old', 'TND', 0, 50, 50, 60, 3, 60), "
            "('w-u2', 'u2', 'Cash', 'TND', 0, 70, 70, NULL, 3, 70)",
          )
          ..customStatement(
            'INSERT INTO categories (id, user_id, name, type, icon, color, '
            'is_default, is_active, created_at, updated_at, sync_status, '
            'local_updated_at) VALUES '
            "('c1', NULL, 'Food', 'expense', 'restaurant', '#E57373', 1, 1, "
            '1, 1, 3, 1)',
          )
          ..customStatement(
            'INSERT INTO transactions (id, user_id, wallet_id, category_id, '
            'amount_minor, currency, type, title, occurred_at, created_at, '
            'updated_at, sync_status, local_updated_at) VALUES '
            "('t1', 'u1', 'w-old', 'c1', 12345, 'TND', 'expense', 'Lunch', "
            '150, 150, 150, 0, 150)',
          );
      },
      validateItems: (newDb) async {
        // The generated v2 snapshot exposes booleans as their SQL integers.
        bool flag(Object? v) => v == true || v == 1;
        final wallets = {
          for (final w in await newDb.select(newDb.wallets).get()) w.id: w,
        };
        expect(wallets, hasLength(4));
        expect(flag(wallets['w-old']!.isDefault), isTrue);
        expect(wallets['w-old']!.openingBalanceMinor, 5000);
        expect(flag(wallets['w-new']!.isDefault), isFalse);
        expect(flag(wallets['w-archived']!.isDefault), isFalse);
        expect(flag(wallets['w-u2']!.isDefault), isTrue);

        final t = await newDb.select(newDb.transactions).getSingle();
        expect(t.amountMinor, 12345);
        expect(t.title, 'Lunch');
        expect(t.walletId, 'w-old');
      },
    );
  });

  // v2 -> v3 adds sync attempts and pull cursor columns with defaults.
  test('migration from v2 to v3 keeps rows and pending state', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 2,
      newVersion: 3,
      createOld: v2.DatabaseAtV2.new,
      createNew: v3.DatabaseAtV3.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch
          ..customStatement(
            'INSERT INTO wallets (id, user_id, name, currency, '
            'opening_balance_minor, created_at, updated_at, archived_at, '
            'sync_status, local_updated_at, is_default) VALUES '
            "('w1', 'u1', 'Cash', 'TND', 0, 100, 100, NULL, 3, 100, 1)",
          )
          ..customStatement(
            'INSERT INTO sync_cursors (user_id, entity, last_pulled_at) '
            "VALUES ('u1', 'transactions', 500)",
          );
      },
      validateItems: (newDb) async {
        final wallet = await newDb.select(newDb.wallets).getSingle();
        expect(wallet.syncAttempts, 0);
        final cursor = await newDb.select(newDb.syncCursors).getSingle();
        expect(cursor.entity, 'transactions');
        expect(cursor.cursorUpdatedAt, equals(null));
      },
    );
  });

  // v3 -> v4 adds parent_id and deleted_at: existing categories stay roots
  // with the same ids and their transactions keep pointing at them.
  test('migration from v3 to v4 keeps categories as roots', () async {
    await verifier.testWithDataIntegrity(
      oldVersion: 3,
      newVersion: 4,
      createOld: v3.DatabaseAtV3.new,
      createNew: v4.DatabaseAtV4.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch
          ..customStatement(
            'INSERT INTO categories (id, user_id, name, type, icon, color, '
            'is_default, is_active, created_at, updated_at, sync_status, '
            'local_updated_at, sync_attempts) VALUES '
            "('c1', 'u1', 'Coffee', 'expense', 'local_cafe', '#E57373', 0, "
            '1, 100, 100, 1, 100, 0)',
          )
          ..customStatement(
            'INSERT INTO wallets (id, user_id, name, currency, '
            'opening_balance_minor, created_at, updated_at, archived_at, '
            'sync_status, local_updated_at, is_default, sync_attempts) '
            "VALUES ('w1', 'u1', 'Cash', 'TND', 0, 100, 100, NULL, 3, 100, "
            '1, 0)',
          )
          ..customStatement(
            'INSERT INTO transactions (id, user_id, wallet_id, category_id, '
            'amount_minor, currency, type, title, occurred_at, created_at, '
            'updated_at, sync_status, local_updated_at, sync_attempts) '
            "VALUES ('t1', 'u1', 'w1', 'c1', 2500, 'TND', 'expense', '', "
            '100, 100, 100, 0, 100, 0)',
          );
      },
      validateItems: (newDb) async {
        final category = await (newDb.select(
          newDb.categories,
        )..where((c) => c.id.equals('c1'))).getSingle();
        expect(category.parentId, equals(null));
        expect(category.deletedAt, equals(null));
        expect(category.syncStatus, SyncStatus.pendingUpdate.index);
        final t = await newDb.select(newDb.transactions).getSingle();
        expect(t.categoryId, 'c1');
      },
    );
  });
}
