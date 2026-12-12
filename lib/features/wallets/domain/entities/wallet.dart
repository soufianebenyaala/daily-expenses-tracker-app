import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:equatable/equatable.dart';

/// Where money is held (MVP: one Cash wallet per user).
class Wallet extends Equatable {
  const Wallet({
    required this.id,
    required this.name,
    required this.currency,
    required this.openingBalance,
    this.isDefault = false,
    this.archivedAt,
  });

  final String id;
  final String name;
  final Currency currency;
  final Money openingBalance;

  /// The user's default wallet (MVP: the Cash wallet).
  final bool isDefault;
  final DateTime? archivedAt;

  bool get isArchived => archivedAt != null;

  @override
  List<Object?> get props => [
    id,
    name,
    currency,
    openingBalance,
    isDefault,
    archivedAt,
  ];
}
