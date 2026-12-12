import 'package:equatable/equatable.dart';

/// Result of the last finished sync run.
enum SyncOutcome {
  /// No run finished yet in this session.
  none,

  /// Everything uploadable was uploaded and the pull completed.
  success,

  /// The server could not be reached; changes stay queued.
  offline,

  /// Some changes were refused by the server and need attention.
  failed,
}

/// What the sync status UI shows (T58).
class SyncSnapshot extends Equatable {
  const SyncSnapshot({
    this.running = false,
    this.outcome = SyncOutcome.none,
    this.lastSyncedAt,
    this.pending = 0,
    this.failed = 0,
  });

  final bool running;
  final SyncOutcome outcome;
  final DateTime? lastSyncedAt;

  /// Local changes not yet on the server (failed ones included).
  final int pending;

  /// Changes the server refused repeatedly; they wait for a retry.
  final int failed;

  /// Only claim "synced" when it is true right now.
  bool get isFullySynced =>
      !running && pending == 0 && outcome == SyncOutcome.success;

  SyncSnapshot copyWith({
    bool? running,
    SyncOutcome? outcome,
    DateTime? lastSyncedAt,
    int? pending,
    int? failed,
  }) => SyncSnapshot(
    running: running ?? this.running,
    outcome: outcome ?? this.outcome,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    pending: pending ?? this.pending,
    failed: failed ?? this.failed,
  );

  @override
  List<Object?> get props => [running, outcome, lastSyncedAt, pending, failed];
}
