import 'dart:async';

import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/set_category_active.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum CategoriesStatus { loading, ready, failure }

class CategoriesState extends Equatable {
  const CategoriesState({
    this.status = CategoriesStatus.loading,
    this.categories = const [],
    this.actionError,
  });

  final CategoriesStatus status;
  final List<Category> categories;

  /// Last failed action (for a snackbar), if any.
  final CategoryError? actionError;

  List<Category> active(TransactionType type) =>
      categories.where((c) => c.type == type && c.isActive).toList();

  List<Category> inactive(TransactionType type) =>
      categories.where((c) => c.type == type && !c.isActive).toList();

  CategoriesState copyWith({
    CategoriesStatus? status,
    List<Category>? categories,
    CategoryError? actionError,
  }) => CategoriesState(
    status: status ?? this.status,
    categories: categories ?? this.categories,
    actionError: actionError,
  );

  @override
  List<Object?> get props => [status, categories, actionError];
}

/// Category management list (T27-T29): watches every category, including
/// inactive ones, and toggles activation.
class CategoriesCubit extends Cubit<CategoriesState> {
  CategoriesCubit(this._watch, this._setActive)
    : super(const CategoriesState()) {
    _subscription = _watch(includeInactive: true).listen(
      (list) => emit(
        state.copyWith(status: CategoriesStatus.ready, categories: list),
      ),
      onError: (Object _) =>
          emit(state.copyWith(status: CategoriesStatus.failure)),
    );
  }

  final WatchCategories _watch;
  final SetCategoryActive _setActive;
  late final StreamSubscription<List<Category>> _subscription;

  Future<void> setActive(Category category, {required bool active}) async {
    try {
      await _setActive(category.id, active: active);
    } on CategoryFailure catch (f) {
      emit(state.copyWith(actionError: f.errors.first));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
