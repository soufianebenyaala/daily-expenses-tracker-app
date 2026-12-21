import 'dart:io';

import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/database/seed_data.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/system_category_labels.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_database.dart';

const billsId = '65c2a553-1d1b-5e1c-a3a3-95aa6718ec35';
const migration =
    'supabase/migrations/20261221000100_default_expense_subcategories.sql';

SystemCategory byName(String name, {String? parent}) =>
    systemCategories.firstWhere(
      (c) =>
          c.name == name && (parent == null || c.parentId == byName(parent).id),
    );

void main() {
  group('built-in hierarchy', () {
    test('has the requested roots, subcategories and items', () {
      final roots = systemCategories.where((c) => c.parentId == null);
      expect(
        roots.map((c) => c.name),
        containsAll([
          'Food & Groceries',
          'Fast Food & Snacks',
          'Drinks',
          'Restaurants & Traditional Food',
          'Household Bills',
        ]),
      );
      expect(byName('Household Bills').id, billsId);
      expect(systemCategories.where((c) => c.name == 'Bills'), isEmpty);
      expect(byName('Tomato').parentId, byName('Vegetables').id);
      expect(byName('Vegetables').parentId, byName('Food & Groceries').id);
      // Drinking water and the water bill stay separate.
      expect(byName('Bottled Water').parentId, byName('Water').id);
      expect(byName('Water').parentId, byName('Drinks').id);
      expect(byName('Water Bill').parentId, billsId);
      expect(
        systemCategories.where((c) => c.parentId == byName('Dry Fruits').id),
        hasLength(5),
      );
    });

    test('is consistent: unique ids, parents first, same type', () {
      final ids = systemCategories.map((c) => c.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      final seen = <String, SystemCategory>{};
      final siblings = <String>{};
      for (final c in systemCategories) {
        if (c.parentId != null) {
          expect(seen, contains(c.parentId), reason: '${c.name} parent');
          expect(seen[c.parentId]!.type, c.type);
        }
        expect(
          siblings.add('${c.type}|${c.parentId}|${c.name.toLowerCase()}'),
          isTrue,
          reason: 'duplicate ${c.name}',
        );
        seen[c.id] = c;
      }
    });

    test('matches the server migration row for row', () {
      final sql = File(migration).readAsStringSync();
      final row = RegExp(
        r"\('([0-9a-f-]{36})'::uuid, '((?:[^']|'')+)', "
        r"(null::uuid|'([0-9a-f-]{36})'::uuid), '([a-z_]+)', '(#[0-9A-F]{6})'\)",
      );
      final server = {
        for (final m in row.allMatches(sql))
          m.group(1)!: (
            m.group(2)!.replaceAll("''", "'"),
            m.group(4),
            m.group(5)!,
            m.group(6)!,
          ),
      };
      expect(server, hasLength(53));
      for (final e in server.entries) {
        final c = systemCategories.firstWhere((c) => c.id == e.key);
        expect((c.name, c.parentId, c.icon, c.color), e.value);
        expect(c.type, 'expense');
      }
    });

    test('every icon is supported and every label is translated', () {
      for (final c in systemCategories) {
        expect(categoryIcon(c.icon), isNot(Icons.circle_outlined));
      }
      final arabic = RegExp('[\u0600-\u06FF]');
      for (final locale in const ['en', 'fr', 'ar']) {
        final l10n = lookupAppLocalizations(Locale(locale));
        for (final c in systemCategories) {
          final category = Category(
            id: c.id,
            name: c.name,
            type: TransactionType.values.byName(c.type),
            icon: c.icon,
            color: c.color,
            isSystem: true,
            isActive: true,
            parentId: c.parentId,
          );
          final label = categoryLabel(category, l10n);
          expect(label.trim(), isNotEmpty);
          if (locale == 'ar') {
            expect(label, contains(arabic), reason: '${c.name} in Arabic');
          }
        }
      }
      final ar = lookupAppLocalizations(const Locale('ar'));
      expect(
        systemCategoryLabel(byName('Bottled Water').id, ar),
        'مياه معدنية',
      );
      // Custom categories keep the name the user typed.
      expect(
        categoryLabel(
          const Category(
            id: 'x',
            name: 'Tomato',
            type: TransactionType.expense,
            icon: 'eco',
            color: '#AED581',
            isSystem: false,
            isActive: true,
          ),
          ar,
        ),
        'Tomato',
      );
    });
  });

  group('local seed', () {
    late AppDatabase db;
    setUp(() => db = openTestDatabase());
    tearDown(() => db.close());

    test(
      'upgrades an install seeded with the old list, idempotently',
      () async {
        await db.select(db.categories).get(); // onCreate seed.
        // Simulate an older install: Bills under its old name, no new rows.
        final newIds = systemCategories
            .map((c) => c.id)
            .toSet()
            .difference(_originalIds);
        await (db.delete(db.categories)..where((c) => c.id.isIn(newIds))).go();
        await (db.update(db.categories)..where((c) => c.id.equals(billsId)))
            .write(const CategoriesCompanion(name: Value('Bills')));
        // A user's own subcategory under Bills and a custom "Tomato".
        final now = DateTime.utc(2026, 12, 20);
        await db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: 'c0000000-0000-0000-0000-000000000001',
                userId: const Value(userA),
                name: 'Gas',
                type: 'expense',
                parentId: const Value(billsId),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: 'c0000000-0000-0000-0000-000000000002',
                userId: const Value(userA),
                name: 'Tomato',
                type: 'expense',
                createdAt: now,
                updatedAt: now,
              ),
            );

        await db.seedSystemCategories();
        await db.seedSystemCategories();

        final rows = await db.select(db.categories).get();
        final system = rows.where((r) => r.userId == null).toList();
        expect(system, hasLength(systemCategories.length));
        for (final c in systemCategories) {
          final r = system.firstWhere((r) => r.id == c.id);
          expect(
            (r.name, r.parentId, r.icon, r.isDefault),
            (
              c.name,
              c.parentId,
              c.icon,
              true,
            ),
          );
        }
        final mine = rows.where((r) => r.userId == userA).toList();
        expect(mine.map((r) => (r.name, r.parentId)), [
          ('Gas', billsId),
          ('Tomato', null),
        ]);
      },
    );
  });
}

/// The 12 categories seeded before the default expense hierarchy.
const _originalIds = {
  '1453d32b-bcc0-5c64-b44d-474ec117d6f8',
  '72ce88ad-8492-5b71-ab92-c10e8c392b2e',
  '7be37ea5-b723-5f87-9605-4177102e86a8',
  billsId,
  '51a2e8eb-c91d-5f77-acf5-2d6c2ef9d41d',
  '9f7be5a9-aeeb-5e84-9f09-ba2b092641a0',
  'c2691fa8-8f53-51b0-bb97-e6121e73498f',
  '4216f15a-6784-5db3-a77b-00de51c07540',
  '72cb9899-ec67-5d77-be49-99bd3b11e79e',
  '0968eed0-3386-558b-9a3c-cc3e2a713cf8',
  '175bc124-8235-5aa9-b738-95fb0ce6e99e',
  'c1770c85-01f1-5b12-b6e9-afba77805fe4',
};
