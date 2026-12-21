import 'dart:async';

import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/category_rollup.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/entities/statistics.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/usecases/statistics_usecases.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/entities/wallet.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class StatisticsEvent {
  const StatisticsEvent();
}

class StatisticsStarted extends StatisticsEvent {
  const StatisticsStarted();
}

class StatisticsMonthChanged extends StatisticsEvent {
  const StatisticsMonthChanged(this.month);
  final Month month;
}

class StatisticsGranularityChanged extends StatisticsEvent {
  const StatisticsGranularityChanged(this.granularity);
  final TrendGranularity granularity;
}

/// Opens a category's subcategories in the breakdown; null goes back to
/// the top-level categories.
class StatisticsCategoryFocused extends StatisticsEvent {
  const StatisticsCategoryFocused(this.categoryId);
  final String? categoryId;
}

class _Updated extends StatisticsEvent {
  const _Updated(this.apply);
  final StatisticsState Function(StatisticsState) apply;
}

enum StatisticsStatus { loading, ready, noWallet, failure }

class StatisticsState extends Equatable {
  const StatisticsState({
    required this.month,
    this.status = StatisticsStatus.loading,
    this.granularity = TrendGranularity.daily,
    this.wallet,
    this.breakdown,
    this.trend,
    this.comparison,
    this.categories = const {},
    this.focusedCategoryId,
  });

  final StatisticsStatus status;
  final Month month;
  final TrendGranularity granularity;
  final Wallet? wallet;

  /// Null while loading.
  final List<CategoryAmount>? breakdown;
  final List<TrendPoint>? trend;
  final MonthComparison? comparison;
  final Map<String, Category> categories;

  /// Category whose subcategories the breakdown shows; null = top level.
  final String? focusedCategoryId;

  CategoryTree get tree => CategoryTree(categories.values);

  /// Breakdown slices for the current level (parents include their
  /// subcategories), or null while loading.
  List<CategoryShare>? get levelBreakdown {
    final b = breakdown;
    if (b == null) return null;
    return CategoryRollup.level(b, tree, parentId: focusedCategoryId);
  }

  /// Root-to-category path of the opened level (empty at the top).
  List<Category> get focusedPath =>
      focusedCategoryId == null ? const [] : tree.pathOf(focusedCategoryId!);

  StatisticsState copyWith({
    StatisticsStatus? status,
    Month? month,
    TrendGranularity? granularity,
    Wallet? wallet,
    List<CategoryAmount>? Function()? breakdown,
    List<TrendPoint>? Function()? trend,
    MonthComparison? Function()? comparison,
    Map<String, Category>? categories,
    String? Function()? focusedCategoryId,
  }) => StatisticsState(
    status: status ?? this.status,
    month: month ?? this.month,
    granularity: granularity ?? this.granularity,
    wallet: wallet ?? this.wallet,
    breakdown: breakdown == null ? this.breakdown : breakdown(),
    trend: trend == null ? this.trend : trend(),
    comparison: comparison == null ? this.comparison : comparison(),
    categories: categories ?? this.categories,
    focusedCategoryId: focusedCategoryId == null
        ? this.focusedCategoryId
        : focusedCategoryId(),
  );

  @override
  List<Object?> get props => [
    status,
    month,
    granularity,
    wallet,
    breakdown,
    trend,
    comparison,
    categories,
    focusedCategoryId,
  ];
}

/// Statistics screen state (T50-T51), live from the local database.
class StatisticsBloc extends Bloc<StatisticsEvent, StatisticsState> {
  StatisticsBloc({
    required this._watchWallets,
    required this._watchCategories,
    required this._watchBreakdown,
    required this._watchTrend,
    required this._watchComparison,
    Clock clock = systemClock,
  }) : super(StatisticsState(month: Month.of(clock()))) {
    on<StatisticsStarted>(_onStarted);
    on<StatisticsMonthChanged>((e, emit) async {
      if (e.month == state.month) return;
      emit(
        state.copyWith(
          month: e.month,
          breakdown: () => null,
          trend: () => null,
          comparison: () => null,
        ),
      );
      await _subscribeData();
    });
    on<StatisticsGranularityChanged>((e, emit) async {
      if (e.granularity == state.granularity) return;
      emit(state.copyWith(granularity: e.granularity, trend: () => null));
      await _subscribeTrend();
    });
    on<StatisticsCategoryFocused>(
      (e, emit) => emit(state.copyWith(focusedCategoryId: () => e.categoryId)),
    );
    on<_Updated>((e, emit) => emit(e.apply(state)));
  }

  final WatchWallets _watchWallets;
  final WatchCategories _watchCategories;
  final WatchCategoryBreakdown _watchBreakdown;
  final WatchTrend _watchTrend;
  final WatchMonthComparison _watchComparison;

  final _base = <StreamSubscription<Object?>>[];
  final _data = <StreamSubscription<Object?>>[];
  StreamSubscription<Object?>? _trendSub;

  void _fail(Object _) => add(
    _Updated((s) => s.copyWith(status: StatisticsStatus.failure)),
  );

  Future<void> _cancelAll(List<StreamSubscription<Object?>> subs) async {
    final copy = [...subs];
    subs.clear();
    for (final s in copy) {
      await s.cancel();
    }
  }

  Future<void> _onStarted(
    StatisticsStarted event,
    Emitter<StatisticsState> emit,
  ) async {
    await _cancelAll(_base);
    emit(state.copyWith(status: StatisticsStatus.loading));
    _base
      ..add(
        _watchCategories(includeInactive: true).listen(
          (list) => add(
            _Updated(
              (s) => s.copyWith(categories: {for (final c in list) c.id: c}),
            ),
          ),
          onError: _fail,
        ),
      )
      ..add(
        _watchWallets().listen((wallets) async {
          final wallet =
              wallets.where((w) => w.isDefault).firstOrNull ??
              wallets.firstOrNull;
          if (wallet == null) {
            add(
              _Updated((s) => s.copyWith(status: StatisticsStatus.noWallet)),
            );
            return;
          }
          if (wallet == state.wallet && _data.isNotEmpty) return;
          add(
            _Updated(
              (s) => s.copyWith(wallet: wallet, status: StatisticsStatus.ready),
            ),
          );
          await _subscribeData(wallet);
        }, onError: _fail),
      );
  }

  Future<void> _subscribeData([Wallet? walletOverride]) async {
    await _cancelAll(_data);
    final wallet = walletOverride ?? state.wallet;
    if (wallet == null) return;
    final month = state.month;
    final currency = wallet.currency;
    _data
      ..add(
        _watchBreakdown(month, currency).listen(
          (list) => add(
            _Updated(
              (s) => s.month == month ? s.copyWith(breakdown: () => list) : s,
            ),
          ),
          onError: _fail,
        ),
      )
      ..add(
        _watchComparison(month, currency).listen(
          (c) => add(
            _Updated(
              (s) => s.month == month ? s.copyWith(comparison: () => c) : s,
            ),
          ),
          onError: _fail,
        ),
      );
    await _subscribeTrend(wallet);
  }

  Future<void> _subscribeTrend([Wallet? walletOverride]) async {
    await _trendSub?.cancel();
    final wallet = walletOverride ?? state.wallet;
    if (wallet == null) return;
    final month = state.month;
    final granularity = state.granularity;
    _trendSub = _watchTrend(month, wallet.currency, granularity).listen(
      (points) => add(
        _Updated(
          (s) => s.month == month && s.granularity == granularity
              ? s.copyWith(trend: () => points)
              : s,
        ),
      ),
      onError: _fail,
    );
  }

  @override
  Future<void> close() async {
    await _cancelAll(_base);
    await _cancelAll(_data);
    await _trendSub?.cancel();
    return super.close();
  }
}
