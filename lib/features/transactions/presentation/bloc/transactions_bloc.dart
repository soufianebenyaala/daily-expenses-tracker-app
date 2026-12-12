import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/delete_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/watch_transactions.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class TransactionsEvent {
  const TransactionsEvent();
}

class TransactionsStarted extends TransactionsEvent {
  const TransactionsStarted();
}

/// Search text; applied after a short pause in typing.
class TransactionsSearchChanged extends TransactionsEvent {
  const TransactionsSearchChanged(this.search);
  final String search;
}

/// Date range, type and category. The search text is kept.
class TransactionsFilterChanged extends TransactionsEvent {
  const TransactionsFilterChanged(this.filter);
  final TransactionFilter filter;
}

class TransactionsFiltersCleared extends TransactionsEvent {
  const TransactionsFiltersCleared();
}

/// Deletes after the UI confirmed (T38).
class TransactionsDeleteRequested extends TransactionsEvent {
  const TransactionsDeleteRequested(this.id);
  final String id;
}

class _FilterApplied extends TransactionsEvent {
  const _FilterApplied();
}

class _CategoriesUpdated extends TransactionsEvent {
  const _CategoriesUpdated(this.categories);
  final List<Category> categories;
}

enum TransactionsStatus { loading, ready, failure }

class TransactionsState extends Equatable {
  const TransactionsState({
    this.status = TransactionsStatus.loading,
    this.transactions = const [],
    this.filter = const TransactionFilter(),
    this.categories = const {},
    this.deleteFailed = false,
  });

  final TransactionsStatus status;

  /// Newest first.
  final List<Transaction> transactions;
  final TransactionFilter filter;

  /// Every category by id, including inactive ones, for labels.
  final Map<String, Category> categories;
  final bool deleteFailed;

  TransactionsState copyWith({
    TransactionsStatus? status,
    List<Transaction>? transactions,
    TransactionFilter? filter,
    Map<String, Category>? categories,
    bool? deleteFailed,
  }) => TransactionsState(
    status: status ?? this.status,
    transactions: transactions ?? this.transactions,
    filter: filter ?? this.filter,
    categories: categories ?? this.categories,
    deleteFailed: deleteFailed ?? false,
  );

  @override
  List<Object?> get props => [
    status,
    transactions,
    filter,
    categories,
    deleteFailed,
  ];
}

/// Transaction history with search and filters (T35-T36, T38).
class TransactionsBloc extends Bloc<TransactionsEvent, TransactionsState> {
  TransactionsBloc({
    required this._watch,
    required this._watchCategories,
    required this._delete,
    this._searchDebounce = const Duration(milliseconds: 300),
  }) : super(const TransactionsState()) {
    on<TransactionsStarted>(_onStarted);
    on<TransactionsSearchChanged>(_onSearch, transformer: restartable());
    on<TransactionsFilterChanged>(
      (e, emit) {
        emit(
          state.copyWith(
            filter: e.filter.copyWith(search: () => state.filter.search),
          ),
        );
        add(const _FilterApplied());
      },
    );
    on<TransactionsFiltersCleared>((e, emit) {
      emit(state.copyWith(filter: const TransactionFilter()));
      add(const _FilterApplied());
    });
    on<_FilterApplied>(_onFilterApplied, transformer: restartable());
    on<_CategoriesUpdated>(
      (e, emit) => emit(
        state.copyWith(categories: {for (final c in e.categories) c.id: c}),
      ),
    );
    on<TransactionsDeleteRequested>(_onDelete);
  }

  final WatchTransactions _watch;
  final WatchCategories _watchCategories;
  final DeleteTransaction _delete;
  final Duration _searchDebounce;
  StreamSubscription<List<Category>>? _categoriesSub;

  Future<void> _onStarted(
    TransactionsStarted event,
    Emitter<TransactionsState> emit,
  ) async {
    await _categoriesSub?.cancel();
    _categoriesSub = _watchCategories(includeInactive: true).listen(
      (list) => add(_CategoriesUpdated(list)),
      onError: (Object _) {},
    );
    add(const _FilterApplied());
  }

  Future<void> _onSearch(
    TransactionsSearchChanged event,
    Emitter<TransactionsState> emit,
  ) async {
    await Future<void>.delayed(_searchDebounce);
    final search = event.search.trim();
    if (search == (state.filter.search ?? '')) return;
    emit(
      state.copyWith(
        filter: state.filter.copyWith(
          search: () => search.isEmpty ? null : search,
        ),
      ),
    );
    add(const _FilterApplied());
  }

  Future<void> _onFilterApplied(
    _FilterApplied event,
    Emitter<TransactionsState> emit,
  ) => emit.forEach<List<Transaction>>(
    _watch(state.filter),
    onData: (list) =>
        state.copyWith(status: TransactionsStatus.ready, transactions: list),
    onError: (_, _) => state.copyWith(status: TransactionsStatus.failure),
  );

  Future<void> _onDelete(
    TransactionsDeleteRequested event,
    Emitter<TransactionsState> emit,
  ) async {
    try {
      await _delete(event.id);
    } on NotFoundFailure {
      // Already gone; the list refreshes on its own.
    } on Failure {
      emit(state.copyWith(deleteFailed: true));
    }
  }

  @override
  Future<void> close() async {
    await _categoriesSub?.cancel();
    return super.close();
  }
}
