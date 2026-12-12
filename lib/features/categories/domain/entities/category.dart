import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:equatable/equatable.dart';

/// A transaction category. System categories ([isSystem]) are shared and
/// read-only; custom ones belong to the user.
class Category extends Equatable {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    required this.isSystem,
    required this.isActive,
  });

  final String id;
  final String name;
  final TransactionType type;

  /// Material icon identifier, for example `restaurant`.
  final String icon;

  /// `#RRGGBB`.
  final String color;
  final bool isSystem;
  final bool isActive;

  @override
  List<Object?> get props => [id, name, type, icon, color, isSystem, isActive];
}
