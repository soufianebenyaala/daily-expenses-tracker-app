import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:equatable/equatable.dart';

/// What the user enters to create or edit a custom category.
class CategoryDraft extends Equatable {
  const CategoryDraft({
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
  });

  final String name;
  final TransactionType type;
  final String icon;
  final String color;

  @override
  List<Object?> get props => [name, type, icon, color];
}

/// Reasons a category cannot be saved.
enum CategoryError {
  nameRequired,
  nameTooLong,
  duplicateName,
  invalidIcon,
  invalidColor,
  systemCategoryReadOnly,
  typeChangeNotAllowed,
}

class CategoryFailure extends ValidationFailure {
  CategoryFailure(this.errors)
    : super('Invalid category: ${errors.join(', ')}');

  final Set<CategoryError> errors;
}

/// Category business rules (T26, T28).
abstract final class CategoryRules {
  static const maxNameLength = 30;

  /// Icon identifiers the app can draw (mapped to Material icons in the UI).
  static const icons = <String>[
    'restaurant',
    'local_cafe',
    'shopping_cart',
    'shopping_bag',
    'directions_bus',
    'local_gas_station',
    'home',
    'receipt_long',
    'bolt',
    'wifi',
    'phone_iphone',
    'local_hospital',
    'medication',
    'school',
    'movie',
    'sports_soccer',
    'fitness_center',
    'pets',
    'child_care',
    'flight',
    'card_giftcard',
    'volunteer_activism',
    'savings',
    'payments',
    'work',
    'account_balance',
    'trending_up',
    'add_circle',
    'more_horiz',
    'circle',
  ];

  /// Suggested colours; any `#RRGGBB` value is accepted.
  static const palette = <String>[
    '#E57373',
    '#F06292',
    '#BA68C8',
    '#9575CD',
    '#7986CB',
    '#64B5F6',
    '#4FC3F7',
    '#4DD0E1',
    '#4DB6AC',
    '#81C784',
    '#AED581',
    '#FFD54F',
    '#FFB74D',
    '#FF8A65',
    '#A1887F',
    '#90A4AE',
  ];

  static final _hexColor = RegExp(r'^#[0-9A-Fa-f]{6}$');

  /// Trims and collapses inner whitespace.
  static String normalizeName(String name) =>
      name.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Key used for the duplicate-name policy: same type, case-insensitive,
  /// ignoring extra spaces. Matches the server's unique index.
  static String nameKey(String name) => normalizeName(name).toLowerCase();

  /// Field checks that need no data. Duplicates are checked by the
  /// repository against existing active categories.
  static Set<CategoryError> validate(CategoryDraft draft) {
    final errors = <CategoryError>{};
    final name = normalizeName(draft.name);
    if (name.isEmpty) errors.add(CategoryError.nameRequired);
    if (name.length > maxNameLength) errors.add(CategoryError.nameTooLong);
    if (!icons.contains(draft.icon)) errors.add(CategoryError.invalidIcon);
    if (!_hexColor.hasMatch(draft.color)) {
      errors.add(CategoryError.invalidColor);
    }
    return errors;
  }
}
