import 'dart:async';

import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/create_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/update_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum CategoryFormStatus { editing, submitting, saved }

class CategoryFormState extends Equatable {
  const CategoryFormState({
    required this.draft,
    this.editingId,
    this.status = CategoryFormStatus.editing,
    this.errors = const {},
    this.showErrors = false,
    this.categories,
  });

  final CategoryDraft draft;

  /// Null when creating.
  final String? editingId;
  final CategoryFormStatus status;

  /// Domain validation errors for the current draft.
  final Set<CategoryError> errors;

  /// Errors are shown after the first save attempt.
  final bool showErrors;

  /// Live categories for the parent picker; null until loaded (or when the
  /// form was opened without a category source).
  final List<Category>? categories;

  bool get isEditing => editingId != null;

  CategoryTree get tree => CategoryTree(categories ?? const []);

  /// Possible parents for the current draft: same type, never the edited
  /// category itself or one of its subcategories.
  List<CategoryTreeEntry> get parentOptions => tree.flatten(
    type: draft.type,
    include: (c) => c.id != editingId,
  );
  bool get canSave => errors.isEmpty && status == CategoryFormStatus.editing;

  CategoryFormState copyWith({
    CategoryDraft? draft,
    CategoryFormStatus? status,
    Set<CategoryError>? errors,
    bool? showErrors,
    List<Category>? categories,
  }) => CategoryFormState(
    draft: draft ?? this.draft,
    editingId: editingId,
    status: status ?? this.status,
    errors: errors ?? this.errors,
    showErrors: showErrors ?? this.showErrors,
    categories: categories ?? this.categories,
  );

  @override
  List<Object?> get props => [
    draft,
    editingId,
    status,
    errors,
    showErrors,
    categories,
  ];
}

/// Create/edit form for custom categories (T28, hierarchy). Validation
/// comes from [CategoryRules]; the widget only renders the result.
class CategoryFormCubit extends Cubit<CategoryFormState> {
  CategoryFormCubit({
    required this._create,
    required this._update,
    WatchCategories? watchCategories,
    Category? existing,
    TransactionType initialType = TransactionType.expense,
    String? initialParentId,
  }) : super(_initial(existing, initialType, initialParentId)) {
    if (watchCategories != null) {
      _subscription = watchCategories(includeInactive: true).listen(
        (list) {
          final next = state.copyWith(categories: list);
          emit(next.copyWith(errors: _validate(next.draft, next)));
        },
        onError: (Object _) {},
      );
    }
  }

  final CreateCategory _create;
  final UpdateCategory _update;
  StreamSubscription<List<Category>>? _subscription;

  static CategoryFormState _initial(
    Category? c,
    TransactionType type,
    String? parentId,
  ) {
    final draft = CategoryDraft(
      name: c?.name ?? '',
      type: c?.type ?? type,
      icon: c?.icon ?? CategoryRules.icons.first,
      color: c?.color ?? CategoryRules.palette.first,
      parentId: c == null ? parentId : c.parentId,
    );
    return CategoryFormState(
      draft: draft,
      editingId: c?.id,
      errors: CategoryRules.validate(draft),
    );
  }

  /// Field rules, plus hierarchy rules once the categories are known.
  static Set<CategoryError> _validate(
    CategoryDraft draft,
    CategoryFormState state,
  ) => {
    ...CategoryRules.validate(draft),
    if (state.categories != null)
      ...CategoryRules.validateParent(
        tree: state.tree,
        type: draft.type,
        parentId: draft.parentId,
        categoryId: state.editingId,
      ),
  };

  void _set(CategoryDraft draft) =>
      emit(state.copyWith(draft: draft, errors: _validate(draft, state)));

  /// Places the category under [parentId] (null = top level). A parent
  /// fixes the type, since parent and child must match.
  void parentChanged(String? parentId) {
    final parent = parentId == null ? null : state.tree[parentId];
    final type = state.isEditing ? null : parent?.type;
    _set(state.draft.copyWith(type: type, parentId: () => parentId));
  }

  void nameChanged(String name) => _set(state.draft.copyWith(name: name));

  void typeChanged(TransactionType type) {
    if (state.isEditing) return; // type is fixed after creation
    final parent = state.draft.parentId == null
        ? null
        : state.tree[state.draft.parentId!];
    // A parent of the other type no longer fits.
    final keepParent = parent == null || parent.type == type;
    _set(
      state.draft.copyWith(
        type: type,
        parentId: keepParent ? null : () => null,
      ),
    );
  }

  void iconChanged(String icon) => _set(state.draft.copyWith(icon: icon));

  void colorChanged(String color) => _set(state.draft.copyWith(color: color));

  Future<void> submit() async {
    if (state.status != CategoryFormStatus.editing) return;
    if (state.errors.isNotEmpty) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    emit(state.copyWith(status: CategoryFormStatus.submitting));
    try {
      if (state.isEditing) {
        await _update(state.editingId!, state.draft);
      } else {
        await _create(state.draft);
      }
      emit(state.copyWith(status: CategoryFormStatus.saved));
    } on CategoryFailure catch (f) {
      emit(
        state.copyWith(
          status: CategoryFormStatus.editing,
          errors: f.errors,
          showErrors: true,
        ),
      );
    } on Failure {
      emit(state.copyWith(status: CategoryFormStatus.editing));
      rethrow;
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
