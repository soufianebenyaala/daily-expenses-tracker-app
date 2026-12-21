import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:equatable/equatable.dart';

/// What the user enters to create or edit a custom category.
class CategoryDraft extends Equatable {
  const CategoryDraft({
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    this.parentId,
  });

  final String name;
  final TransactionType type;
  final String icon;
  final String color;

  /// Parent category; null creates (or keeps) a root category.
  final String? parentId;

  CategoryDraft copyWith({
    String? name,
    TransactionType? type,
    String? icon,
    String? color,
    String? Function()? parentId,
  }) => CategoryDraft(
    name: name ?? this.name,
    type: type ?? this.type,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    parentId: parentId == null ? this.parentId : parentId(),
  );

  @override
  List<Object?> get props => [name, type, icon, color, parentId];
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

  /// The chosen parent does not exist, was deleted or is not visible.
  parentNotFound,

  /// Parent and child must both be income or both be expense.
  parentTypeMismatch,

  /// The category itself or one of its descendants was chosen as parent.
  circularParent,

  /// Deletion refused: live subcategories depend on the category.
  hasSubcategories,

  /// Deletion refused: transactions use the category.
  hasTransactions,

  /// Deletion refused: budgets use the category.
  hasBudgets,
}

/// What depends on a category, checked before it can be deleted.
class CategoryDeletionImpact extends Equatable {
  const CategoryDeletionImpact({
    required this.subcategories,
    required this.transactions,
    required this.budgets,
  });

  /// Live direct subcategories (active or inactive).
  final int subcategories;

  /// Non-deleted transactions assigned directly to the category.
  final int transactions;

  /// Non-deleted budgets on the category.
  final int budgets;

  /// Nothing depends on the category: it can be deleted.
  bool get canDelete => subcategories == 0 && transactions == 0 && budgets == 0;

  Set<CategoryError> get blockers => {
    if (subcategories > 0) CategoryError.hasSubcategories,
    if (transactions > 0) CategoryError.hasTransactions,
    if (budgets > 0) CategoryError.hasBudgets,
  };

  @override
  List<Object?> get props => [subcategories, transactions, budgets];
}

/// Input of `MoveCategory`.
class MoveCategoryParams extends Equatable {
  const MoveCategoryParams({required this.categoryId, this.newParentId});

  final String categoryId;

  /// Null moves the category to the top level.
  final String? newParentId;

  @override
  List<Object?> get props => [categoryId, newParentId];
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
    'shopping_basket',
    'eco',
    'local_florist',
    'grain',
    'set_meal',
    'bakery_dining',
    'egg',
    'lunch_dining',
    'cake',
    'cookie',
    'breakfast_dining',
    'tapas',
    'local_drink',
    'coffee',
    'emoji_food_beverage',
    'water_drop',
    'restaurant_menu',
    'outdoor_grill',
    'soup_kitchen',
    'key',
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

  /// Hierarchy checks for placing [categoryId] (null when creating) of
  /// [type] under [parentId], given the current [tree]. Mirrors the server
  /// trigger `check_category_hierarchy`.
  static Set<CategoryError> validateParent({
    required CategoryTree tree,
    required TransactionType type,
    required String? parentId,
    String? categoryId,
  }) {
    if (parentId == null) return const {};
    if (categoryId != null && tree.isInSubtree(parentId, categoryId)) {
      return {CategoryError.circularParent};
    }
    final parent = tree[parentId];
    if (parent == null) return {CategoryError.parentNotFound};
    if (parent.type != type) return {CategoryError.parentTypeMismatch};
    return const {};
  }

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
