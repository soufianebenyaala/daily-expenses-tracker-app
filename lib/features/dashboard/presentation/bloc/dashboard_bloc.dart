import 'dart:async';

import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_progress.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/entities/budget.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/category_rollup.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/usecases/dashboard_usecases.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/entities/wallet.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class DashboardEvent {
  const DashboardEvent();
}

class DashboardStarted extends DashboardEvent {
  const DashboardStarted();
}

/// Switches every monthly metric to [month] (T43).
class DashboardMonthChanged extends DashboardEvent {
  const DashboardMonthChanged(this.month);
  final Month month;
}

class _Updated extends DashboardEvent {
  const _Updated(this.apply);
  final DashboardState Function(DashboardState) apply;
}

class _Failed extends DashboardEvent {
  const _Failed();
}

enum DashboardStatus { loading, ready, noWallet, failure }

class DashboardState extends Equatable {
  const DashboardState({
    required this.month,
    this.status = DashboardStatus.loading,
    this.wallet,
    this.balance,
    this.totals,
    this.spending = const [],
    this.recent = const [],
    this.budget,
    this.budgetLoaded = false,
    this.categories = const {},
  });

  final DashboardStatus status;
  final Month month;
  final Wallet? wallet;

  /// Lifetime balance of [wallet], independent of [month].
  final Money? balance;

  /// Cash flow of [month].
  final PeriodTotals? totals;

  /// Expenses by category for [month], largest first.
  final List<CategoryAmount> spending;

  /// Latest transactions of [month].
  final List<Transaction> recent;
  final Budget? budget;
  final bool budgetLoaded;
  final Map<String, Category> categories;

  BudgetProgress? get budgetProgress {
    final b = budget;
    final t = totals;
    if (b == null || t == null) return null;
    return BudgetProgress(budget: b, spent: t.expenses);
  }

  /// Expenses per top-level category (subcategories rolled up), largest
  /// first.
  List<CategoryShare> get spendingByTopCategory =>
      CategoryRollup.level(spending, CategoryTree(categories.values));

  /// True until the first values for the current month arrive.
  bool get isLoadingMonth => totals == null || balance == null;

  DashboardState copyWith({
    DashboardStatus? status,
    Month? month,
    Wallet? wallet,
    Money? balance,
    PeriodTotals? Function()? totals,
    List<CategoryAmount>? spending,
    List<Transaction>? recent,
    Budget? Function()? budget,
    bool? budgetLoaded,
    Map<String, Category>? categories,
  }) => DashboardState(
    status: status ?? this.status,
    month: month ?? this.month,
    wallet: wallet ?? this.wallet,
    balance: balance ?? this.balance,
    totals: totals == null ? this.totals : totals(),
    spending: spending ?? this.spending,
    recent: recent ?? this.recent,
    budget: budget == null ? this.budget : budget(),
    budgetLoaded: budgetLoaded ?? this.budgetLoaded,
    categories: categories ?? this.categories,
  );

  @override
  List<Object?> get props => [
    status,
    month,
    wallet,
    balance,
    totals,
    spending,
    recent,
    budget,
    budgetLoaded,
    categories,
  ];
}

/// Home dashboard (T41). Watches local data, so any transaction change
/// updates every figure without a manual refresh.
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({
    required this._watchWallets,
    required this._watchCategories,
    required this._watchBalance,
    required this._watchTotals,
    required this._watchSpending,
    required this._watchRecent,
    required this._watchBudget,
    Clock clock = systemClock,
  }) : super(DashboardState(month: Month.of(clock()))) {
    on<DashboardStarted>(_onStarted);
    on<DashboardMonthChanged>(_onMonthChanged);
    on<_Updated>((e, emit) => emit(e.apply(state)));
    on<_Failed>(
      (e, emit) => emit(state.copyWith(status: DashboardStatus.failure)),
    );
  }

  final WatchWallets _watchWallets;
  final WatchCategories _watchCategories;
  final WatchWalletBalance _watchBalance;
  final WatchMonthTotals _watchTotals;
  final WatchSpendingByCategory _watchSpending;
  final WatchRecentTransactions _watchRecent;
  final WatchMonthBudget _watchBudget;

  final _base = <StreamSubscription<Object?>>[];
  final _walletSubs = <StreamSubscription<Object?>>[];
  final _monthSubs = <StreamSubscription<Object?>>[];

  StreamSubscription<T> _listen<T>(
    Stream<T> stream,
    DashboardState Function(DashboardState, T) apply,
  ) => stream.listen(
    (value) => add(_Updated((s) => apply(s, value))),
    onError: (Object _) => add(const _Failed()),
  );

  Future<void> _cancel(List<StreamSubscription<Object?>> subs) async {
    final copy = [...subs];
    subs.clear();
    for (final s in copy) {
      await s.cancel();
    }
  }

  Future<void> _onStarted(
    DashboardStarted event,
    Emitter<DashboardState> emit,
  ) async {
    await _cancel(_base);
    await _cancel(_walletSubs);
    await _cancel(_monthSubs);
    emit(state.copyWith(status: DashboardStatus.loading));
    _base
      ..add(
        _listen<List<Category>>(
          _watchCategories(includeInactive: true),
          (s, List<Category> list) =>
              s.copyWith(categories: {for (final c in list) c.id: c}),
        ),
      )
      ..add(
        _watchWallets().listen(
          (wallets) => unawaited(_onWallets(wallets)),
          onError: (Object _) => add(const _Failed()),
        ),
      );
  }

  Future<void> _onWallets(List<Wallet> wallets) async {
    final wallet =
        wallets.where((w) => w.isDefault).firstOrNull ?? wallets.firstOrNull;
    if (wallet == null) {
      add(_Updated((s) => s.copyWith(status: DashboardStatus.noWallet)));
      return;
    }
    if (wallet == state.wallet && _walletSubs.isNotEmpty) return;
    await _cancel(_walletSubs);
    add(_Updated((s) => s.copyWith(wallet: wallet)));
    _walletSubs.add(
      _listen<Money>(
        _watchBalance(wallet.id),
        (s, Money b) => s.copyWith(balance: b, status: _readyIf(s)),
      ),
    );
    await _subscribeMonth(wallet, state.month);
  }

  DashboardStatus _readyIf(DashboardState s) =>
      s.status == DashboardStatus.failure ? s.status : DashboardStatus.ready;

  Future<void> _subscribeMonth(Wallet wallet, Month month) async {
    await _cancel(_monthSubs);
    final currency = wallet.currency;
    _monthSubs
      ..add(
        _listen<PeriodTotals>(
          _watchTotals(month, currency),
          (s, PeriodTotals t) => s.month == month
              ? s.copyWith(totals: () => t, status: _readyIf(s))
              : s,
        ),
      )
      ..add(
        _listen<List<CategoryAmount>>(
          _watchSpending(month, currency),
          (s, List<CategoryAmount> list) =>
              s.month == month ? s.copyWith(spending: list) : s,
        ),
      )
      ..add(
        _listen<List<Transaction>>(
          _watchRecent(month),
          (s, List<Transaction> list) =>
              s.month == month ? s.copyWith(recent: list) : s,
        ),
      )
      ..add(
        _listen<Budget?>(
          _watchBudget(month),
          (s, Budget? b) => s.month == month
              ? s.copyWith(budget: () => b, budgetLoaded: true)
              : s,
        ),
      );
  }

  Future<void> _onMonthChanged(
    DashboardMonthChanged event,
    Emitter<DashboardState> emit,
  ) async {
    if (event.month == state.month) return;
    emit(
      state.copyWith(
        month: event.month,
        totals: () => null,
        spending: const [],
        recent: const [],
        budget: () => null,
        budgetLoaded: false,
      ),
    );
    final wallet = state.wallet;
    if (wallet != null) await _subscribeMonth(wallet, event.month);
  }

  @override
  Future<void> close() async {
    await _cancel(_base);
    await _cancel(_walletSubs);
    await _cancel(_monthSubs);
    return super.close();
  }
}
