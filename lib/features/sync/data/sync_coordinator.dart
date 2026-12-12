import 'dart:async';

import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_engine.dart';
import 'package:daily_expenses_tracker/features/sync/domain/entities/sync_snapshot.dart';
import 'package:daily_expenses_tracker/features/sync/domain/repositories/sync_controller.dart';
import 'package:drift/drift.dart';

/// Decides when to sync (T57): after sign-in, when the connection comes
/// back, shortly after local changes, on app resume (see the app shell)
/// and when the user taps retry. Runs never overlap: a request during a
/// run schedules exactly one more run afterwards.
class SyncCoordinator implements SyncController {
  SyncCoordinator({
    required this._engine,
    required this._db,
    required this._user,
    required this._authStatus,
    required this._connectivity,
    this._clock = systemClock,
    this.changeDebounce = const Duration(seconds: 3),
  });

  final SyncEngine _engine;
  final AppDatabase _db;
  final CurrentUser _user;
  final AuthStatusNotifier _authStatus;
  final Stream<bool> _connectivity;
  final Clock _clock;
  final Duration changeDebounce;

  final _snapshots = StreamController<SyncSnapshot>.broadcast();
  SyncSnapshot _current = const SyncSnapshot();
  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<(int, int)>? _countsSub;
  Timer? _debounce;
  Future<void>? _running;
  bool _again = false;
  bool _againRetryFailed = false;
  bool _online = true;
  String? _activeUser;

  @override
  SyncSnapshot get current => _current;

  @override
  Stream<SyncSnapshot> watch() async* {
    yield _current;
    yield* _snapshots.stream;
  }

  void _emit(SyncSnapshot s) {
    _current = s;
    if (!_snapshots.isClosed) _snapshots.add(s);
  }

  /// Begins following auth and connectivity changes.
  void start() {
    _authStatus.addListener(_onAuthChanged);
    _connectivitySub = _connectivity.distinct().listen((online) {
      final cameBack = online && !_online;
      _online = online;
      if (cameBack) unawaited(syncNow());
    });
    _onAuthChanged();
  }

  void _onAuthChanged() {
    final signedIn = _authStatus.value == AuthStatus.authenticated;
    final userId = _user.id;
    if (signedIn && userId != null) {
      if (_activeUser == userId) return;
      _activeUser = userId;
      unawaited(_countsSub?.cancel());
      _countsSub = _watchCounts(userId).listen(_onCounts);
      unawaited(syncNow());
    } else if (!signedIn && _activeUser != null) {
      _activeUser = null;
      _debounce?.cancel();
      unawaited(_countsSub?.cancel());
      _countsSub = null;
      _emit(const SyncSnapshot());
    }
  }

  void _onCounts((int, int) counts) {
    final (pending, failed) = counts;
    final grew = pending > _current.pending;
    _emit(_current.copyWith(pending: pending, failed: failed));
    // New local changes: upload soon, batching quick edits together.
    if (grew && _online) {
      _debounce?.cancel();
      _debounce = Timer(changeDebounce, () => unawaited(syncNow()));
    }
  }

  @override
  Future<void> syncNow({bool retryFailed = false}) {
    if (_activeUser == null || _user.id == null) return Future.value();
    final running = _running;
    if (running != null) {
      _again = true;
      _againRetryFailed |= retryFailed;
      return running;
    }
    final run = _loop(retryFailed);
    _running = run;
    return run;
  }

  Future<void> _loop(bool retryFailed) async {
    var retry = retryFailed;
    try {
      do {
        _again = false;
        _againRetryFailed = false;
        await _runOnce(retry);
        retry = _againRetryFailed;
      } while (_again && _activeUser != null);
    } finally {
      _running = null;
    }
  }

  Future<void> _runOnce(bool retryFailed) async {
    _debounce?.cancel();
    _emit(_current.copyWith(running: true));
    SyncOutcome outcome;
    DateTime? syncedAt;
    try {
      final report = await _engine.run(retryFailed: retryFailed);
      if (report.offline) {
        outcome = SyncOutcome.offline;
      } else if (report.refused > 0) {
        outcome = SyncOutcome.failed;
      } else {
        outcome = SyncOutcome.success;
        syncedAt = _clock();
      }
    } on NotSignedInFailure {
      outcome = SyncOutcome.none;
    } on Object {
      // Unexpected error: nothing is lost locally; report and allow retry.
      outcome = SyncOutcome.failed;
    }
    _emit(
      _current.copyWith(
        running: false,
        outcome: outcome,
        lastSyncedAt: syncedAt,
      ),
    );
  }

  /// (pending, failed) change counts for the user, live.
  Stream<(int, int)> _watchCounts(String userId) {
    final tables = <TableInfo<Table, dynamic>>[
      _db.wallets,
      _db.categories,
      _db.transactions,
      _db.budgets,
    ];
    final unions = tables
        .map(
          (t) =>
              'SELECT sync_attempts FROM ${t.actualTableName} '
              'WHERE user_id = ?1 AND sync_status != ?2',
        )
        .followedBy([
          'SELECT sync_attempts FROM profiles '
              'WHERE id = ?1 AND sync_status != ?2',
        ])
        .join(' UNION ALL ');
    return _db
        .customSelect(
          'SELECT COUNT(*) AS pending, '
          'COALESCE(SUM(CASE WHEN sync_attempts >= ?3 THEN 1 ELSE 0 END), 0) '
          'AS failed FROM ($unions)',
          variables: [
            Variable.withString(userId),
            Variable.withInt(SyncStatus.synced.index),
            Variable.withInt(_engine.maxAttempts),
          ],
          readsFrom: {...tables, _db.profiles},
        )
        .watchSingle()
        .map((r) => (r.read<int>('pending'), r.read<int>('failed')));
  }

  Future<void> dispose() async {
    _authStatus.removeListener(_onAuthChanged);
    _debounce?.cancel();
    await _connectivitySub?.cancel();
    await _countsSub?.cancel();
    await _snapshots.close();
  }
}
