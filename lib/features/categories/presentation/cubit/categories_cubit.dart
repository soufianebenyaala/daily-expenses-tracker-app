import 'dart:async';

import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/delete_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/move_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/set_category_active.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum CategoriesStatus { loading, ready, failure }

/// Successful actions, for a snackbar.
enum CategoryAction { moved, deleted }

class CategoriesState extends Equatable {
  const CategoriesState({
    this.status = CategoriesStatus.loading,
    this.categories = const [],
    this.expanded = const {},
    this.actionError,
    this.lastAction,
  });

  final CategoriesStatus status;
  final List<Category> categories;

  /// Categories whose subcategories are shown.
  final Set<String> expanded;

  /// Last failed action (for a snackbar), if any.
  final CategoryError? actionError;

  /// Last successful move or delete (for a snackbar), if any.
  final CategoryAction? lastAction;

  CategoryTree get tree => CategoryTree(categories);

  List<Category> active(TransactionType type) =>
      categories.where((c) => c.type == type && c.isActive).toList();

  List<Category> inactive(TransactionType type) =>
      categories.where((c) => c.type == type && !c.isActive).toList();

  /// Rows to show for one type: roots, plus the children of every expanded
  /// category (recursively), in display order.
  List<CategoryTreeEntry> visibleRows(TransactionType type) {
    final t = tree;
    return t.flatten(
      type: type,
      include: (c) {
        final parent = t.parentOf(c.id);
        return parent == null || _allExpanded(t, parent.id);
      },
    );
  }

  bool _allExpanded(CategoryTree t, String id) =>
      expanded.contains(id) &&
      t.ancestorsOf(id).every((a) => expanded.contains(a.id));

  CategoriesState copyWith({
    CategoriesStatus? status,
    List<Category>? categories,
    Set<String>? expanded,
    CategoryError? actionError,
    CategoryAction? lastAction,
  }) => CategoriesState(
    status: status ?? this.status,
    categories: categories ?? this.categories,
    expanded: expanded ?? this.expanded,
    actionError: actionError,
    lastAction: lastAction,
  );

  @override
  List<Object?> get props => [
    status,
    categories,
    expanded,
    actionError,
    lastAction,
  ];
}

/// Category management (T27-T29, hierarchy): watches every live category,
/// including inactive ones, and handles expand/collapse, activation, moves
/// and safe deletion. Hierarchy rules live in the domain layer.
class CategoriesCubit extends Cubit<CategoriesState> {
  CategoriesCubit(
    this._watch,
    this._setActive, {
    required this._move,
    required this._impact,
    required this._delete,
  }) : super(const CategoriesState()) {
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
  final MoveCategory _move;
  final GetCategoryDeletionImpact _impact;
  final DeleteCategory _delete;
  late final StreamSubscription<List<Category>> _subscription;

  void toggleExpanded(String categoryId) {
    final next = {...state.expanded};
    if (!next.remove(categoryId)) next.add(categoryId);
    emit(state.copyWith(expanded: next));
  }

  /// Expands [categoryId] and its ancestors, for example after adding a
  /// subcategory so the new row is visible.
  void reveal(String categoryId) {
    final t = state.tree;
    emit(
      state.copyWith(
        expanded: {
          ...state.expanded,
          categoryId,
          for (final a in t.ancestorsOf(categoryId)) a.id,
        },
      ),
    );
  }

  Future<void> setActive(Category category, {required bool active}) async {
    try {
      await _setActive(category.id, active: active);
    } on CategoryFailure catch (f) {
      emit(state.copyWith(actionError: f.errors.first));
    }
  }

  /// Valid new parents for [category]: same type, never itself or one of
  /// its descendants.
  List<CategoryTreeEntry> moveTargets(Category category) =>
      state.tree.validParentsFor(category);

  Future<void> move(Category category, String? newParentId) async {
    try {
      await _move(
        MoveCategoryParams(categoryId: category.id, newParentId: newParentId),
      );
      if (newParentId != null) reveal(newParentId);
      emit(state.copyWith(lastAction: CategoryAction.moved));
    } on CategoryFailure catch (f) {
      emit(state.copyWith(actionError: f.errors.first));
    }
  }

  /// What blocks deleting [category]; the page explains it before asking.
  Future<CategoryDeletionImpact?> deletionImpact(Category category) async {
    try {
      return await _impact(category.id);
    } on Failure {
      return null;
    }
  }

  Future<void> delete(Category category) async {
    try {
      await _delete(category.id);
      emit(state.copyWith(lastAction: CategoryAction.deleted));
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
