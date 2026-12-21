import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/features/sync/data/datasources/sync_remote_data_source.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_tables.dart';
import 'package:drift/drift.dart';

typedef Delay = Future<void> Function(Duration);

/// Summary of one sync run.
class SyncReport {
  const SyncReport({
    required this.pulled,
    required this.uploaded,
    required this.refused,
    required this.offline,
  });

  final int pulled;
  final int uploaded;

  /// Rows the server refused in this run (kept locally, marked failed).
  final int refused;

  /// The run stopped because the server could not be reached.
  final bool offline;
}

/// One sync run (T54-T56): pull server changes into Drift, then upload
/// local pending creates, updates and deletes. Tables run in foreign-key
/// order. Nothing local is ever discarded on failure.
class SyncEngine {
  SyncEngine(
    this._db,
    this._remote,
    this._user, {
    this._clock = systemClock,
    Delay? delay,
    this.maxAttempts = 5,
    this.pageSize = 500,
    this.transientRetries = 3,
  }) : _delay = delay ?? Future<void>.delayed;

  final AppDatabase _db;
  final SyncRemoteDataSource _remote;
  final CurrentUser _user;
  final Clock _clock;
  final Delay _delay;

  /// Refusals after which a row waits for a manual retry.
  final int maxAttempts;
  final int pageSize;

  /// Tries per call for network errors, with exponential backoff.
  final int transientRetries;

  late final List<SyncTable<Table, DataClass>> tables = [
    ProfileSyncTable(_db),
    WalletSyncTable(_db),
    CategorySyncTable(_db),
    TransactionSyncTable(_db),
    BudgetSyncTable(_db),
  ];

  Future<SyncReport> run({bool retryFailed = false}) async {
    final userId = _user.id;
    if (userId == null) throw const NotSignedInFailure();
    var pulled = 0;
    var uploaded = 0;
    var refused = 0;
    try {
      for (final t in tables) {
        pulled += await _pull(t, userId);
      }
      // Regular rows in table order, then late rows (category tombstones
      // must follow the transactions and budgets that stopped using them).
      final lateRows = <(SyncTable<Table, DataClass>, DataClass)>[];
      Future<void> upload(SyncTable<Table, DataClass> t, DataClass row) async {
        try {
          final serverTime = await _withRetry(() => t.upsert(_remote, row));
          await t.markSynced(row, parseServerTime(serverTime));
          uploaded++;
        } on SyncRemoteException catch (e) {
          if (e.kind.isTransient) rethrow;
          await t.markFailed(row, e.kind.code);
          refused++;
        }
      }

      for (final t in tables) {
        if (retryFailed) await t.resetAttempts(userId);
        final rows = await t.pending(userId, maxAttempts: maxAttempts);
        for (final row in rows) {
          if (t.isLateUpload(row)) {
            lateRows.add((t, row));
          } else {
            await upload(t, row);
          }
        }
      }
      for (final (t, row) in lateRows) {
        await upload(t, row);
      }
    } on SyncRemoteException catch (e) {
      if (!e.kind.isTransient) rethrow;
      return SyncReport(
        pulled: pulled,
        uploaded: uploaded,
        refused: refused,
        offline: true,
      );
    }
    return SyncReport(
      pulled: pulled,
      uploaded: uploaded,
      refused: refused,
      offline: false,
    );
  }

  /// Pulls every page of server changes after the stored cursor.
  Future<int> _pull(SyncTable<Table, DataClass> t, String userId) async {
    var count = 0;
    while (true) {
      final cursor =
          await (_db.select(_db.syncCursors)..where(
                (c) => c.userId.equals(userId) & c.entity.equals(t.remoteTable),
              ))
              .getSingleOrNull();
      final page = await _withRetry(
        () => _remote.fetchChanges(
          t.remoteTable,
          userId: userId,
          ownerColumn: t.ownerColumn,
          limit: pageSize,
          afterUpdatedAt: cursor?.cursorUpdatedAt,
          afterId: cursor?.cursorId,
        ),
      );
      if (page.isEmpty) return count;
      await _db.transaction(() async {
        for (final json in page) {
          // Server rows always belong to the caller (RLS); skip anything
          // else defensively.
          if (json[t.ownerColumn] != userId) continue;
          await t.applyRemote(json);
        }
        final last = page.last;
        await _db
            .into(_db.syncCursors)
            .insertOnConflictUpdate(
              SyncCursorsCompanion.insert(
                userId: userId,
                entity: t.remoteTable,
                lastPulledAt: _clock(),
                cursorUpdatedAt: Value(last['updated_at'] as String),
                cursorId: Value(last['id'] as String),
              ),
            );
      });
      count += page.length;
      if (page.length < pageSize) return count;
    }
  }

  Future<R> _withRetry<R>(Future<R> Function() call) async {
    var attempt = 0;
    while (true) {
      try {
        return await call();
      } on SyncRemoteException catch (e) {
        attempt++;
        if (e.kind != SyncErrorKind.network || attempt >= transientRetries) {
          rethrow;
        }
        await _delay(Duration(seconds: 1 << (attempt - 1)));
      }
    }
  }
}

extension on SyncTable<Table, DataClass> {
  Future<String> upsert(SyncRemoteDataSource remote, DataClass row) =>
      insertable
      ? remote.upsert(remoteTable, toRemote(row))
      : remote.update(remoteTable, toRemote(row));
}
