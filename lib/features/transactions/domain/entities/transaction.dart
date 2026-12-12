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

  final DateTime? start;
  final DateTime? end;
  final TransactionType? type;
  final String? categoryId;
  final String? search;
  final int? limit;

  @override
  List<Object?> get props => [start, end, type, categoryId, search, limit];
}
