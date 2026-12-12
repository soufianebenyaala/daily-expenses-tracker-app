import 'package:daily_expenses_tracker/features/sync/domain/entities/sync_snapshot.dart';

/// Runs and reports background sync (T57-T58).
abstract interface class SyncController {
  Stream<SyncSnapshot> watch();

  SyncSnapshot get current;

  /// Starts a sync run, or schedules one right after the current run.
  /// [retryFailed] also retries changes that failed too often.
  Future<void> syncNow({bool retryFailed = false});
}
