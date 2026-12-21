import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/transaction_rules.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/add_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/delete_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/get_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/update_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/utils/amount_input.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/entities/wallet.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Events

sealed class TransactionFormEvent {
  const TransactionFormEvent();
}

/// Loads wallets and categories, and the record when editing.
class TransactionFormStarted extends TransactionFormEvent {
  const TransactionFormStarted({this.transactionId});
  final String? transactionId;
}

class TransactionTypeChanged extends TransactionFormEvent {
  const TransactionTypeChanged(this.type);
  final TransactionType type;
}

class TransactionAmountKeyPressed extends TransactionFormEvent {
  const TransactionAmountKeyPressed(this.key);
  final AmountKey key;
}

/// Taps a category in the picker: selects it (when it can be selected) and
/// opens its subcategories, if any, so the user can go deeper or stop.
class TransactionCategorySelected extends TransactionFormEvent {
  const TransactionCategorySelected(this.categoryId);
  final String categoryId;
}

/// Shows the subcategories of [categoryId] in the picker; null shows the
/// top-level categories (back navigation).
class TransactionCategoryBrowsed extends TransactionFormEvent {
  const TransactionCategoryBrowsed(this.categoryId);
  final String? categoryId;
}

class TransactionWalletSelected extends TransactionFormEvent {
  const TransactionWalletSelected(this.walletId);
  final String walletId;
}

class TransactionTitleChanged extends TransactionFormEvent {
  const TransactionTitleChanged(this.title);
  final String title;
}

class TransactionNotesChanged extends TransactionFormEvent {
  const TransactionNotesChanged(this.notes);
  final String notes;
}

class TransactionDateChanged extends TransactionFormEvent {
  const TransactionDateChanged(this.occurredAt);
  final DateTime occurredAt;
}

class TransactionFormSubmitted extends TransactionFormEvent {
  const TransactionFormSubmitted();
}

/// Deletes the record being edited (after the UI confirmed).
class TransactionDeleteConfirmed extends TransactionFormEvent {
  const TransactionDeleteConfirmed();
}

// State

enum TransactionFormStatus {
  loading,
  ready,
  submitting,
  saved,
  deleted,
  notFound,
  loadFailure,
}

class TransactionFormState extends Equatable {
  const TransactionFormState({
    required this.occurredAt,
    this.status = TransactionFormStatus.loading,
    this.editing,
    this.type = TransactionType.expense,
    this.amountText = '',
    this.categoryId,
    this.walletId,
    this.title = '',
    this.notes = '',
    this.wallets = const [],
    this.allCategories = const [],
    this.serverErrors = const {},
    this.showErrors = false,
    this.saveFailed = false,
    this.browseCategoryId,
  });

  final TransactionFormStatus status;

  /// The stored record when editing, null when creating.
  final Transaction? editing;
  final TransactionType type;

  /// Keypad text, `.` as decimal separator.
  final String amountText;
  final String? categoryId;
  final String? walletId;
  final String title;
  final String notes;
  final DateTime occurredAt;
  final List<Wallet> wallets;

  /// Live categories of both types, active or not. Inactive ones only
  /// appear in the picker to reach active subcategories, or when the
  /// edited record still uses them.
  final List<Category> allCategories;

  /// Category whose subcategories the picker shows; null = top level.
  final String? browseCategoryId;

  /// Errors reported by the repository on the last submit.
  final Set<TransactionError> serverErrors;
  final bool showErrors;

  /// The last save failed for a reason other than validation.
  final bool saveFailed;

  bool get isEditing => editing != null;

  Wallet? get wallet {
    for (final w in wallets) {
      if (w.id == walletId) return w;
    }
    return null;
  }

  Currency get currency => wallet?.currency ?? Currency.tnd;

  Money? get amount =>
      amountText.isEmpty ? null : Money.tryParse(amountText, currency);

  /// Categories offered for the current type.
  List<Category> get categories =>
      allCategories.where((c) => c.type == type).toList();

  /// Hierarchy of the current type's categories.
  CategoryTree get tree => CategoryTree(categories);

  /// A category can be chosen when active, or when it is the record's
  /// current category (editing a transaction keeps its category).
  bool isSelectable(Category c) => c.isActive || c.id == categoryId;

  /// Shown in the picker: selectable, or leading to something selectable.
  bool isVisibleInPicker(Category c, [CategoryTree? t]) {
    if (isSelectable(c)) return true;
    return (t ?? tree).descendantsOf(c.id).any(isSelectable);
  }

  /// The picker's current level.
  List<Category> get pickerCategories {
    final t = tree;
    final parent = browseCategoryId != null && t.contains(browseCategoryId!)
        ? browseCategoryId
        : null;
    return t
        .childrenOf(parent)
        .where((c) => c.type == type && isVisibleInPicker(c, t))
        .toList();
  }

  /// True when [c] has subcategories the picker can show.
  bool hasPickerChildren(Category c) {
    final t = tree;
    return t.childrenOf(c.id).any((child) => isVisibleInPicker(child, t));
  }

  /// Root-to-category path of the browsed level (empty at the top level).
  List<Category> get browsePath =>
      browseCategoryId == null ? const [] : tree.pathOf(browseCategoryId!);

  /// Root-to-category path of the selection, for `Food / Fruit / Apple`.
  List<Category> get selectedPath =>
      categoryId == null ? const [] : tree.pathOf(categoryId!);

  Set<TransactionError> get errors => {
    ...TransactionRules.validate(
      amount: amount,
      walletId: walletId,
      categoryId: categoryId,
      title: title,
      notes: notes,
    ),
    ...serverErrors,
  };

  /// Save is enabled only for valid input while idle (T32).
  bool get canSubmit => status == TransactionFormStatus.ready && errors.isEmpty;

  TransactionFormState copyWith({
    TransactionFormStatus? status,
    Transaction? editing,
    TransactionType? type,
    String? amountText,
    String? Function()? categoryId,
    String? walletId,
    String? title,
    String? notes,
    DateTime? occurredAt,
    List<Wallet>? wallets,
    List<Category>? allCategories,
    Set<TransactionError>? serverErrors,
    bool? showErrors,
    bool? saveFailed,
    String? Function()? browseCategoryId,
  }) => TransactionFormState(
    status: status ?? this.status,
    editing: editing ?? this.editing,
    type: type ?? this.type,
    amountText: amountText ?? this.amountText,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    walletId: walletId ?? this.walletId,
    title: title ?? this.title,
    notes: notes ?? this.notes,
    occurredAt: occurredAt ?? this.occurredAt,
    wallets: wallets ?? this.wallets,
    allCategories: allCategories ?? this.allCategories,
    serverErrors: serverErrors ?? const {},
    showErrors: showErrors ?? this.showErrors,
    saveFailed: saveFailed ?? false,
    browseCategoryId: browseCategoryId == null
        ? this.browseCategoryId
        : browseCategoryId(),
  );

  @override
  List<Object?> get props => [
    browseCategoryId,
    status,
    editing,
    type,
    amountText,
    categoryId,
    walletId,
    title,
    notes,
    occurredAt,
    wallets,
    allCategories,
    serverErrors,
    showErrors,
    saveFailed,
  ];
}

/// Add/edit transaction form (T33). All business validation comes from
/// [TransactionRules] and the repository; the widget only renders state.
class TransactionFormBloc
    extends Bloc<TransactionFormEvent, TransactionFormState> {
  TransactionFormBloc({
    required this._add,
    required this._update,
    required this._delete,
    required this._get,
    required this._watchWallets,
    required this._watchCategories,
    Clock clock = systemClock,
  }) : super(TransactionFormState(occurredAt: clock().toLocal())) {
    on<TransactionFormStarted>(_onStarted);
    on<TransactionTypeChanged>(_onTypeChanged);
    on<TransactionAmountKeyPressed>(_onAmountKey);
    on<TransactionCategorySelected>(_onCategorySelected);
    on<TransactionCategoryBrowsed>(
      (e, emit) => emit(state.copyWith(browseCategoryId: () => e.categoryId)),
    );
    on<TransactionWalletSelected>(
      (e, emit) => emit(state.copyWith(walletId: e.walletId)),
    );
    on<TransactionTitleChanged>(
      (e, emit) => emit(state.copyWith(title: e.title)),
    );
    on<TransactionNotesChanged>(
      (e, emit) => emit(state.copyWith(notes: e.notes)),
    );
    on<TransactionDateChanged>(
      (e, emit) => emit(state.copyWith(occurredAt: e.occurredAt)),
    );
    // droppable: a second tap while saving is ignored (T33).
    on<TransactionFormSubmitted>(_onSubmitted, transformer: droppable());
    on<TransactionDeleteConfirmed>(_onDelete, transformer: droppable());
  }

  final AddTransaction _add;
  final UpdateTransaction _update;
  final DeleteTransaction _delete;
  final GetTransaction _get;
  final WatchWallets _watchWallets;
  final WatchCategories _watchCategories;

  Future<void> _onStarted(
    TransactionFormStarted event,
    Emitter<TransactionFormState> emit,
  ) async {
    try {
      final wallets = await _watchWallets().first;
      final categories = await _watchCategories(includeInactive: true).first;
      final id = event.transactionId;
      if (id == null) {
        final wallet =
            wallets.where((w) => w.isDefault).firstOrNull ??
            wallets.firstOrNull;
        emit(
          state.copyWith(
            status: TransactionFormStatus.ready,
            wallets: wallets,
            allCategories: categories,
            walletId: wallet?.id,
          ),
        );
        return;
      }
      final t = await _get(id);
      if (t == null) {
        emit(state.copyWith(status: TransactionFormStatus.notFound));
        return;
      }
      final all = [...categories];
      final editingState = state.copyWith(
        type: t.type,
        categoryId: () => t.categoryId,
        allCategories: all,
      );
      final tree = editingState.tree;
      // Open the picker where the selection is visible: inside it when it
      // has subcategories, otherwise among its siblings.
      final selected = tree[t.categoryId];
      final browse =
          selected != null && editingState.hasPickerChildren(selected)
          ? t.categoryId
          : tree.parentOf(t.categoryId)?.id;
      emit(
        state.copyWith(
          status: TransactionFormStatus.ready,
          editing: t,
          type: t.type,
          amountText: t.amount.toDecimalString(),
          categoryId: () => t.categoryId,
          walletId: t.walletId,
          title: t.title,
          notes: t.notes ?? '',
          occurredAt: t.occurredAt.toLocal(),
          wallets: wallets,
          allCategories: all,
          browseCategoryId: () => browse,
        ),
      );
    } on Failure {
      emit(state.copyWith(status: TransactionFormStatus.loadFailure));
    }
  }

  void _onTypeChanged(
    TransactionTypeChanged event,
    Emitter<TransactionFormState> emit,
  ) {
    if (event.type == state.type) return;
    // The category must match the type, so a type switch clears it.
    emit(
      state.copyWith(
        type: event.type,
        categoryId: () => null,
        browseCategoryId: () => null,
      ),
    );
  }

  void _onCategorySelected(
    TransactionCategorySelected event,
    Emitter<TransactionFormState> emit,
  ) {
    final category = state.tree[event.categoryId];
    if (category == null) {
      emit(state.copyWith(categoryId: () => event.categoryId));
      return;
    }
    final drillDown = state.hasPickerChildren(category);
    emit(
      state.copyWith(
        categoryId: state.isSelectable(category) ? () => category.id : null,
        browseCategoryId: drillDown ? () => category.id : null,
      ),
    );
  }

  void _onAmountKey(
    TransactionAmountKeyPressed event,
    Emitter<TransactionFormState> emit,
  ) => emit(
    state.copyWith(
      amountText: applyAmountKey(
        state.amountText,
        event.key,
        decimals: state.currency.decimals,
      ),
    ),
  );

  Future<void> _onSubmitted(
    TransactionFormSubmitted event,
    Emitter<TransactionFormState> emit,
  ) async {
    if (state.status != TransactionFormStatus.ready) return;
    if (!state.canSubmit) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    emit(state.copyWith(status: TransactionFormStatus.submitting));
    final notes = state.notes.trim().isEmpty ? null : state.notes;
    try {
      final editing = state.editing;
      if (editing == null) {
        await _add(
          NewTransaction(
            walletId: state.walletId!,
            categoryId: state.categoryId!,
            amount: state.amount!,
            type: state.type,
            title: state.title,
            notes: notes,
            occurredAt: state.occurredAt,
          ),
        );
      } else {
        await _update(
          Transaction(
            id: editing.id,
            walletId: state.walletId!,
            categoryId: state.categoryId!,
            amount: state.amount!,
            type: state.type,
            title: state.title,
            notes: notes,
            occurredAt: state.occurredAt,
            createdAt: editing.createdAt,
            updatedAt: editing.updatedAt,
          ),
        );
      }
      emit(state.copyWith(status: TransactionFormStatus.saved));
    } on TransactionFailure catch (f) {
      emit(
        state.copyWith(
          status: TransactionFormStatus.ready,
          serverErrors: f.errors,
          showErrors: true,
        ),
      );
    } on NotFoundFailure {
      emit(state.copyWith(status: TransactionFormStatus.notFound));
    } on Failure {
      emit(
        state.copyWith(status: TransactionFormStatus.ready, saveFailed: true),
      );
    }
  }

  Future<void> _onDelete(
    TransactionDeleteConfirmed event,
    Emitter<TransactionFormState> emit,
  ) async {
    final editing = state.editing;
    if (editing == null || state.status != TransactionFormStatus.ready) {
      return;
    }
    emit(state.copyWith(status: TransactionFormStatus.submitting));
    try {
      await _delete(editing.id);
      emit(state.copyWith(status: TransactionFormStatus.deleted));
    } on NotFoundFailure {
      emit(state.copyWith(status: TransactionFormStatus.notFound));
    } on Failure {
      emit(
        state.copyWith(status: TransactionFormStatus.ready, saveFailed: true),
      );
    }
  }
}
