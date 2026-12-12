import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:equatable/equatable.dart';

/// An income or expense record. [amount] is always positive; [type] gives
/// the direction.
class Transaction extends Equatable {
  const Transaction({
    required this.id,
    required this.walletId,
    required this.categoryId,
    required this.amount,
    required this.type,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
    this.title = '',
    this.notes,
  });

  final String id;
  final String walletId;
  final String categoryId;
  final Money amount;
  final TransactionType type;
  final String title;
  final String? notes;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Transaction copyWith({
    String? walletId,
    String? categoryId,
    Money? amount,
    TransactionType? type,
    String? title,
    String? notes,
    DateTime? occurredAt,
  }) => Transaction(
    id: id,
    walletId: walletId ?? this.walletId,
    categoryId: categoryId ?? this.categoryId,
    amount: amount ?? this.amount,
    type: type ?? this.type,
    title: title ?? this.title,
    notes: notes ?? this.notes,
    occurredAt: occurredAt ?? this.occurredAt,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  @override
  List<Object?> get props => [
    id,
    walletId,
    categoryId,
    amount,
    type,
    title,
    notes,
    occurredAt,
    createdAt,
    updatedAt,
  ];
}

/// Input for creating a transaction; the repository assigns id and times.
class NewTransaction extends Equatable {
  const NewTransaction({
    required this.walletId,
    required this.categoryId,
    required this.amount,
    required this.type,
    required this.occurredAt,
    this.title = '',
    this.notes,
  });

  final String walletId;
  final String categoryId;
  final Money amount;
  final TransactionType type;
  final String title;
  final String? notes;
  final DateTime occurredAt;

  @override
  List<Object?> get props => [
    walletId,
    categoryId,
    amount,
    type,
    title,
    notes,
    occurredAt,
  ];
}

/// History filters. [start] is inclusive and [end] exclusive.
class TransactionFilter extends Equatable {
  const TransactionFilter({
    this.start,
    this.end,
    this.type,
    this.categoryId,
    this.search,
    this.limit,
  });

  /// Covers whole local calendar days, from the start of [firstDay] to the
  /// end of [lastDay] in the device's time zone (T36).
  factory TransactionFilter.localDays(
    DateTime firstDay,
    DateTime lastDay, {
    TransactionType? type,
    String? categoryId,
    String? search,
  }) => TransactionFilter(
    start: DateTime(firstDay.year, firstDay.month, firstDay.day),
    end: DateTime(lastDay.year, lastDay.month, lastDay.day + 1),
    type: type,
    categoryId: categoryId,
    search: search,
  );

  final DateTime? start;
  final DateTime? end;
  final TransactionType? type;
  final String? categoryId;
  final String? search;
  final int? limit;

  bool get hasDateRange => start != null || end != null;

  bool get isEmpty =>
      !hasDateRange &&
      type == null &&
      categoryId == null &&
      (search?.trim().isEmpty ?? true);

  /// Pass a function to set a nullable field, for example
  /// `copyWith(type: () => null)` clears the type.
  TransactionFilter copyWith({
    DateTime? Function()? start,
    DateTime? Function()? end,
    TransactionType? Function()? type,
    String? Function()? categoryId,
    String? Function()? search,
  }) => TransactionFilter(
    start: start == null ? this.start : start(),
    end: end == null ? this.end : end(),
    type: type == null ? this.type : type(),
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    search: search == null ? this.search : search(),
    limit: limit,
  );

  @override
  List<Object?> get props => [start, end, type, categoryId, search, limit];
}
