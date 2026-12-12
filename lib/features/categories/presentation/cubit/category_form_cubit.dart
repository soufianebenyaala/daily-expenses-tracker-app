import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/create_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/update_category.dart';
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
  });

  final CategoryDraft draft;

  /// Null when creating.
  final String? editingId;
  final CategoryFormStatus status;

  /// Domain validation errors for the current draft.
  final Set<CategoryError> errors;

  /// Errors are shown after the first save attempt.
  final bool showErrors;

  bool get isEditing => editingId != null;
  bool get canSave => errors.isEmpty && status == CategoryFormStatus.editing;

  CategoryFormState copyWith({
    CategoryDraft? draft,
    CategoryFormStatus? status,
    Set<CategoryError>? errors,
    bool? showErrors,
  }) => CategoryFormState(
    draft: draft ?? this.draft,
    editingId: editingId,
    status: status ?? this.status,
    errors: errors ?? this.errors,
    showErrors: showErrors ?? this.showErrors,
  );

  @override
  List<Object?> get props => [draft, editingId, status, errors, showErrors];
}

/// Create/edit form for custom categories (T28). Validation comes from
/// [CategoryRules]; the widget only renders the result.
class CategoryFormCubit extends Cubit<CategoryFormState> {
  CategoryFormCubit({
    required this._create,
    required this._update,
    Category? existing,
    TransactionType initialType = TransactionType.expense,
  }) : super(_initial(existing, initialType));

  final CreateCategory _create;
  final UpdateCategory _update;

  static CategoryFormState _initial(Category? c, TransactionType type) {
    final draft = CategoryDraft(
      name: c?.name ?? '',
      type: c?.type ?? type,
      icon: c?.icon ?? CategoryRules.icons.first,
      color: c?.color ?? CategoryRules.palette.first,
    );
    return CategoryFormState(
      draft: draft,
      editingId: c?.id,
      errors: CategoryRules.validate(draft),
    );
  }

  void _set(CategoryDraft draft) => emit(
    state.copyWith(draft: draft, errors: CategoryRules.validate(draft)),
  );

  void nameChanged(String name) => _set(
    CategoryDraft(
      name: name,
      type: state.draft.type,
      icon: state.draft.icon,
      color: state.draft.color,
    ),
  );

  void typeChanged(TransactionType type) {
    if (state.isEditing) return; // type is fixed after creation
    _set(
      CategoryDraft(
        name: state.draft.name,
        type: type,
        icon: state.draft.icon,
        color: state.draft.color,
      ),
    );
  }

  void iconChanged(String icon) => _set(
    CategoryDraft(
      name: state.draft.name,
      type: state.draft.type,
      icon: icon,
      color: state.draft.color,
    ),
  );

  void colorChanged(String color) => _set(
    CategoryDraft(
      name: state.draft.name,
      type: state.draft.type,
      icon: state.draft.icon,
      color: color,
    ),
  );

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
}
