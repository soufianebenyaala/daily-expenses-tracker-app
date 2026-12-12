import 'dart:async';

import 'package:daily_expenses_tracker/features/sync/domain/entities/sync_snapshot.dart';
import 'package:daily_expenses_tracker/features/sync/domain/repositories/sync_controller.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Exposes the sync status to widgets (T58).
class SyncCubit extends Cubit<SyncSnapshot> {
  SyncCubit(this._controller) : super(_controller.current) {
    _sub = _controller.watch().listen(emit);
  }

  final SyncController _controller;
  late final StreamSubscription<SyncSnapshot> _sub;

  Future<void> syncNow() => _controller.syncNow(retryFailed: state.failed > 0);

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
