import 'dart:async';

import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_progress.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_rules.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/usecases/budget_usecases.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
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
    this.categoryBudgets,
    this.categories = const [],
  });

  final BudgetsStatus status;
  final Month month;
  final Wallet? wallet;
  final BudgetOverview? overview;

  /// Set once after a successful save or remove, for a snackbar.
  final BudgetAction? lastAction;
  final bool actionFailed;

  /// Category budgets of [month] with progress; null while loading or when
  /// the screen was built without category budgets.
  final List<CategoryBudgetProgress>? categoryBudgets;

  /// Live categories, for the category budget picker.
  final List<Category> categories;

  /// Expense categories that can get a budget this month (active, without
  /// one yet), as an indented hierarchy. Inactive parents stay listed when
  /// an active subcategory needs them for context.
  List<CategoryTreeEntry> get budgetCategoryOptions {
    final tree = CategoryTree(categories);
    final taken = {
      for (final b in categoryBudgets ?? const <CategoryBudgetProgress>[])
        b.budget.categoryId,
    };
    bool eligible(Category c) => c.isActive && !taken.contains(c.id);
    return tree.flatten(
      type: TransactionType.expense,
      include: (c) => eligible(c) || tree.descendantsOf(c.id).any(eligible),
    );
  }

  BudgetsState copyWith({
    BudgetsStatus? status,
    Month? month,
    Wallet? wallet,
    BudgetOverview? Function()? overview,
    BudgetAction? lastAction,
    bool? actionFailed,
    List<CategoryBudgetProgress>? Function()? categoryBudgets,
    List<Category>? categories,
  }) => BudgetsState(
    status: status ?? this.status,
    month: month ?? this.month,
    wallet: wallet ?? this.wallet,
    overview: overview == null ? this.overview : overview(),
    lastAction: lastAction,
    actionFailed: actionFailed ?? false,
    categoryBudgets: categoryBudgets == null
        ? this.categoryBudgets
        : categoryBudgets(),
    categories: categories ?? this.categories,
  );

  @override
  List<Object?> get props => [
    status,
    month,
    wallet,
    overview,
    lastAction,
    actionFailed,
    categoryBudgets,
    categories,
  ];
}

/// Budgets screen (T45-T47, category budgets). Watches the month's budgets
/// and expenses, so adding, editing or deleting an expense updates the
/// progress at once. Category budgets are optional: without their use
/// cases the screen shows the overall budget only.
class BudgetsCubit extends Cubit<BudgetsState> {
  BudgetsCubit({
    required this._watchWallets,
    required this._watchOverview,
    required this._save,
    required this._delete,
    this._watchCategoryBudgets,
    this._saveCategoryBudget,
    this._deleteCategoryBudget,
    this._watchCategories,
    Clock clock = systemClock,
  }) : super(BudgetsState(month: Month.of(clock())));

  final WatchWallets _watchWallets;
  final WatchBudgetOverview _watchOverview;
  final SaveMonthlyBudget _save;
  final DeleteMonthlyBudget _delete;
  final WatchCategoryBudgets? _watchCategoryBudgets;
  final SaveCategoryBudget? _saveCategoryBudget;
  final DeleteCategoryBudget? _deleteCategoryBudget;
  final WatchCategories? _watchCategories;

  StreamSubscription<List<Wallet>>? _walletSub;
  StreamSubscription<BudgetOverview>? _overviewSub;
  StreamSubscription<List<CategoryBudgetProgress>>? _categoryBudgetsSub;
  StreamSubscription<List<Category>>? _categoriesSub;

  bool get supportsCategoryBudgets => _watchCategoryBudgets != null;

  Future<void> start() async {
    await _walletSub?.cancel();
    await _categoriesSub?.cancel();
    emit(state.copyWith(status: BudgetsStatus.loading));
    _categoriesSub = _watchCategories
        ?.call(includeInactive: true)
        .listen(
          (list) => emit(state.copyWith(categories: list)),
          onError: (Object _) {},
        );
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
    await _categoryBudgetsSub?.cancel();
    _categoryBudgetsSub = _watchCategoryBudgets
        ?.call(month, wallet.currency)
        .listen(
          (list) {
            if (month == state.month) {
              emit(state.copyWith(categoryBudgets: () => list));
            }
          },
          onError: (Object _) =>
              emit(state.copyWith(status: BudgetsStatus.failure)),
        );
  }

  Future<void> monthChanged(Month month) async {
    if (month == state.month) return;
    emit(
      state.copyWith(
        month: month,
        overview: () => null,
        categoryBudgets: () => null,
      ),
    );
    await _subscribe();
  }

  /// Creates or updates a category budget for the current month. Returns
  /// the validation errors, empty when saved.
  Future<Set<BudgetError>> saveCategoryBudget(
    String categoryId,
    Money? amount,
  ) async {
    final save = _saveCategoryBudget;
    if (save == null) return const {};
    try {
      await save(
        CategoryBudgetParams(
          year: state.month.year,
          month: state.month.month,
          categoryId: categoryId,
          amount: amount,
        ),
      );
      emit(state.copyWith(lastAction: BudgetAction.saved));
      return const {};
    } on BudgetFailure catch (f) {
      return f.errors;
    } on Failure {
      emit(state.copyWith(actionFailed: true));
      return const {};
    }
  }

  Future<void> removeCategoryBudget(String categoryId) async {
    final delete = _deleteCategoryBudget;
    if (delete == null) return;
    try {
      await delete(
        CategoryBudgetParams(
          year: state.month.year,
          month: state.month.month,
          categoryId: categoryId,
        ),
      );
      emit(state.copyWith(lastAction: BudgetAction.removed));
    } on Failure {
      emit(state.copyWith(actionFailed: true));
    }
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
    await _categoryBudgetsSub?.cancel();
    await _categoriesSub?.cancel();
    return super.close();
  }
}
