// Drift column getters reference themselves inside check() by design.
// ignore_for_file: recursive_getters

import 'package:daily_expenses_tracker/core/database/tables/sync_columns.dart';
import 'package:drift/drift.dart';

export 'sync_columns.dart';

// Local mirrors of the Supabase tables (supabase/migrations). Column names
// match the server (snake_case in SQL). Money is integer minor units.
// UUIDs are stored as text. Every user-owned row carries user_id so the
// cache can be scoped to, and cleared for, the signed-in user.

/// Mirrors `public.profiles` (one row per signed-in user on this device).
@DataClassName('ProfileRow')
class Profiles extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get displayName => text().nullable()();
  TextColumn get preferredCurrency =>
      text().withDefault(const Constant('TND'))();
  TextColumn get language => text().withDefault(const Constant('en'))();
  TextColumn get theme => text().withDefault(const Constant('system'))();
  IntColumn get firstDayOfWeek => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Mirrors `public.wallets`.
@DataClassName('WalletRow')
class Wallets extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get currency => text().withDefault(const Constant('TND'))();
  IntColumn get openingBalanceMinor =>
      integer().withDefault(const Constant(0))();

  /// The user's default wallet (one per user). Added in schema v2.
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get archivedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Mirrors `public.categories`. A null [userId] is a shared system category.
///
/// [parentId] links a subcategory to its parent (v4). It deliberately has no
/// local foreign key: pulled pages arrive in `updated_at` order, so a child
/// can land before its parent. The repositories and `CategoryTree` treat a
/// missing parent as a root until it arrives; the server enforces the link.
@DataClassName('CategoryRow')
@TableIndex(name: 'categories_parent_idx', columns: {#parentId})
class Categories extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get name => text()();

  /// `income` or `expense`.
  TextColumn get type => text().check(type.isIn(const ['income', 'expense']))();
  TextColumn get icon => text().withDefault(const Constant('circle'))();
  TextColumn get color => text().withDefault(const Constant('#808080'))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  /// Parent category; null for a root category (v4).
  TextColumn get parentId => text().nullable()();

  /// Tombstone so deletions sync to other devices (v4).
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Mirrors `public.transactions`.
@DataClassName('TransactionRow')
@TableIndex(name: 'transactions_user_date_idx', columns: {#userId, #occurredAt})
@TableIndex(name: 'transactions_sync_status_idx', columns: {#syncStatus})
class Transactions extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get walletId => text().references(Wallets, #id)();
  TextColumn get categoryId => text().references(Categories, #id)();
  IntColumn get amountMinor =>
      integer().check(amountMinor.isBiggerThanValue(0))();
  TextColumn get currency => text()();

  /// `income` or `expense`.
  TextColumn get type => text().check(type.isIn(const ['income', 'expense']))();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  /// Soft delete (tombstone) so offline deletes can be synced.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Mirrors `public.budgets`. A null [categoryId] is the overall budget.
@DataClassName('BudgetRow')
class Budgets extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  IntColumn get amountMinor =>
      integer().check(amountMinor.isBiggerThanValue(0))();
  TextColumn get currency => text()();
  IntColumn get month => integer().check(month.isBetweenValues(1, 12))();
  IntColumn get year => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Local-only pull cursors: last server `updated_at` pulled per table and
/// user (spec 5.1 step 6).
@DataClassName('SyncCursorRow')
class SyncCursors extends Table {
  TextColumn get userId => text()();
  TextColumn get entity => text()();
  DateTimeColumn get lastPulledAt => dateTime()();

  /// Exact server `updated_at` (ISO 8601, microseconds) and id of the last
  /// pulled row: the keyset cursor for the next pull (v3, T55).
  TextColumn get cursorUpdatedAt => text().nullable()();
  TextColumn get cursorId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {userId, entity};
}
