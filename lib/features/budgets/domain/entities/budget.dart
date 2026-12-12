import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:equatable/equatable.dart';

/// Spending limit for one calendar month. A null [categoryId] is the overall
/// budget (the only kind in the MVP).
class Budget extends Equatable {
  const Budget({
    required this.id,
    required this.amount,
    required this.year,
    required this.month,
    this.categoryId,
  });

  final String id;
  final Money amount;
  final int year;
  final int month;
  final String? categoryId;

  @override
  List<Object?> get props => [id, amount, year, month, categoryId];
}
