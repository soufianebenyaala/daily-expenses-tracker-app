import 'dart:async';

import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/wallets/data/repositories/local_wallet_repository.dart';

/// Drift-backed [DashboardRepository] (T20). Aggregation runs in SQLite on
/// integer minor units.
class LocalDashboardRepository implements DashboardRepository {
  LocalDashboardRepository(this._db, this._user);

  final AppDatabase _db;
  final CurrentUser _user;

  String get _userId => _user.id ?? (throw const NotSignedInFailure());

  @override
  Stream<PeriodTotals> watchTotals({
    required Currency currency,
    required DateTime start,
    required DateTime end,
  }) => _db.transactionsDao
      .watchTotalsByType(
        _userId,
        currency: currency.code,
        start: start.toUtc(),
        end: end.toUtc(),
      )
      .map(
        (totals) => PeriodTotals(
          income: Money(totals[TransactionType.income.name] ?? 0, currency),
          expenses: Money(totals[TransactionType.expense.name] ?? 0, currency),
        ),
      );

  @override
  Stream<List<CategoryAmount>> watchTotalsByCategory({
    required TransactionType type,
    required Currency currency,
    required DateTime start,
    required DateTime end,
  }) => _db.transactionsDao
      .watchTotalsByCategory(
        _userId,
        type: type.name,
        currency: currency.code,
        start: start.toUtc(),
        end: end.toUtc(),
      )
      .map(
        (rows) => [
          for (final r in rows)
            CategoryAmount(
              categoryId: r.categoryId,
              amount: Money(r.totalMinor, currency),
            ),
        ],
      );

  @override
  Stream<Money> watchWalletBalance(String walletId) {
    final userId = _userId;
    // Closed through onCancel when the listener unsubscribes.
    // ignore: close_sinks
    final controller = StreamController<Money>();
    StreamSubscription<int>? netSub;
    final walletSub = _db.walletsDao
        .watchWallets(userId, includeArchived: true)
        .map((ws) => ws.where((w) => w.id == walletId).firstOrNull)
        .distinct()
        .listen((row) async {
          await netSub?.cancel();
          if (row == null) {
            controller.addError(NotFoundFailure('Wallet $walletId not found.'));
            return;
          }
          final wallet = LocalWalletRepository.toWallet(row);
          netSub = _db.transactionsDao
              .watchWalletNet(userId, walletId)
              .listen(
                (net) => controller.add(
                  wallet.openingBalance + Money(net, wallet.currency),
                ),
                onError: controller.addError,
              );
        }, onError: controller.addError);
    controller.onCancel = () async {
      await netSub?.cancel();
      await walletSub.cancel();
    };
    return controller.stream;
  }
}
