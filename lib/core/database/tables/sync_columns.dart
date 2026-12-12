import 'package:drift/drift.dart';

/// Local sync state of a row (spec section 5.2).
enum SyncStatus { pendingCreate, pendingUpdate, pendingDelete, synced }

/// Local-only columns used by the sync service (phase 10). They are never
/// sent to Supabase.
mixin SyncColumns on Table {
  IntColumn get syncStatus =>
      intEnum<SyncStatus>().withDefault(Constant(SyncStatus.synced.index))();

  /// Time of the latest local change.
  DateTimeColumn get localUpdatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  /// Latest known server `updated_at`; null until first synced.
  DateTimeColumn get serverUpdatedAt => dateTime().nullable()();

  /// Short diagnostic from the last failed sync. No server internals.
  TextColumn get lastSyncError => text().nullable()();

  /// Failed upload attempts since the last success (v3, T52). Rows that
  /// reach the limit wait for a manual retry.
  IntColumn get syncAttempts => integer().withDefault(const Constant(0))();
}
