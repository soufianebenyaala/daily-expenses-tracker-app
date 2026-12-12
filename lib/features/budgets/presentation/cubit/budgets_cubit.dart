import 'dart:async';

import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/usecases/budget_usecases.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/entities/wallet.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum BudgetsStatus { loading, ready, noWallet, failure }

enum BudgetAction { saved, removed }

class BudgetsState extends Equatable {
  const BudgetsState({
    required this.month,
    this.status = BudgetsStatus.loading,
    this.wallet,
    this.overview,
    this.lastAction,
    this.actionFailed = false,
  });

  final BudgetsStatus status;
  final Month month;
  final Wallet? wallet;
  final BudgetOverview? overview;

  /// Set once after a successful save or remove, for a snackbar.
  final BudgetAction? lastAction;
  final bool actionFailed;

  BudgetsState copyWith({
    BudgetsStatus? status,
    Month? month,
    Wallet? wallet,
    BudgetOverview? Function()? overview,
    BudgetAction? lastAction,
    bool? actionFailed,
  }) => BudgetsState(
    status: status ?? this.status,
    month: month ?? this.month,
    wallet: wallet ?? this.wallet,
    overview: overview == null ? this.overview : overview(),
    lastAction: lastAction,
    actionFailed: actionFailed ?? false,
  );

  @override
  List<Object?> get props => [
    status,
    month,
    wallet,
    overview,
    lastAction,
    actionFailed,
  ];
}

/// Budgets screen (T45-T47). Watches the month's budget and expenses, so
/// adding, editing or deleting an expense updates the progress at once.
class BudgetsCubit extends Cubit<BudgetsState> {
  BudgetsCubit({
    required this._watchWallets,
    required this._watchOverview,
    required this._save,
    required this._delete,
    Clock clock = systemClock,
  }) : super(BudgetsState(month: Month.of(clock())));

  final WatchWallets _watchWallets;
  final WatchBudgetOverview _watchOverview;
  final SaveMonthlyBudget _save;
  final DeleteMonthlyBudget _delete;

  StreamSubscription<List<Wallet>>? _walletSub;
  StreamSubscription<BudgetOverview>? _overviewSub;

  Future<void> start() async {
    await _walletSub?.cancel();
    emit(state.copyWith(status: BudgetsStatus.loading));
    _walletSub = _watchWallets().listen(
      (wallets) async {
        final wallet =
            wallets.where((w) => w.isDefault).firstOrNull ??
            wallets.firstOrNull;
        if (wallet == null) {
          emit(state.copyWith(status: BudgetsStatus.noWallet));
          return;
        }
        if (wallet == state.wallet && _overviewSub != null) return;
        emit(state.copyWith(wallet: wallet));
        await _subscribe();
      },
      onError: (Object _) =>
          emit(state.copyWith(status: BudgetsStatus.failure)),
    );
  }

  Future<void> _subscribe() async {
    await _overviewSub?.cancel();
    final wallet = state.wallet;
    if (wallet == null) return;
    final month = state.month;
    _overviewSub = _watchOverview(month, wallet.currency).listen(
      (o) {
        if (o.month == state.month) {
          emit(state.copyWith(status: BudgetsStatus.ready, overview: () => o));
        }
      },
      onError: (Object _) =>
          emit(state.copyWith(status: BudgetsStatus.failure)),
    );
  }

  Future<void> monthChanged(Month month) async {
    if (month == state.month) return;
    emit(state.copyWith(month: month, overview: () => null));
    await _subscribe();
  }

  /// Returns the validation errors, empty when saved.
  Future<Set<BudgetError>> save(Money? amount) async {
    try {
      await _save(state.month, amount);
      emit(state.copyWith(lastAction: BudgetAction.saved));
      return const {};
    } on BudgetFailure catch (f) {
      return f.errors;
    } on Failure {
      emit(state.copyWith(actionFailed: true));
      return const {};
    }
  }

  Future<void> remove() async {
    try {
      await _delete(state.month);
      emit(state.copyWith(lastAction: BudgetAction.removed));
    } on Failure {
      emit(state.copyWith(actionFailed: true));
    }
  }

  @override
  Future<void> close() async {
    await _walletSub?.cancel();
    await _overviewSub?.cancel();
    return super.close();
  }
}
