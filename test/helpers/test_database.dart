import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/database/seed_data.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

const userA = 'aaaaaaaa-0000-0000-0000-000000000001';
const userB = 'bbbbbbbb-0000-0000-0000-000000000002';
final testNow = DateTime.utc(2026, 12, 12, 10);

/// First seeded expense / income category.
final foodId = systemCategories.firstWhere((c) => c.name == 'Food').id;
final transportId = systemCategories
    .firstWhere((c) => c.name == 'Transport')
    .id;
final salaryId = systemCategories.firstWhere((c) => c.name == 'Salary').id;

/// Number of seeded expense categories (all levels).
final systemExpenseCount = systemCategories
    .where((c) => c.type == 'expense')
    .length;

AppDatabase openTestDatabase() => AppDatabase(NativeDatabase.memory());

Future<void> insertWallet(
  AppDatabase db, {
  required String id,
  required String userId,
  String currency = 'TND',
  int openingBalanceMinor = 0,
}) => db
    .into(db.wallets)
    .insert(
      WalletsCompanion.insert(
        id: id,
        userId: userId,
        name: 'Cash',
        currency: Value(currency),
        openingBalanceMinor: Value(openingBalanceMinor),
        createdAt: testNow,
        updatedAt: testNow,
      ),
    );
