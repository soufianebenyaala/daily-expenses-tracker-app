import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/system_category_labels.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Material icon for a category icon id (see `CategoryRules.icons`).
IconData categoryIcon(String id) => _icons[id] ?? Icons.circle_outlined;

const _icons = <String, IconData>{
  'restaurant': Icons.restaurant,
  'local_cafe': Icons.local_cafe,
  'shopping_cart': Icons.shopping_cart,
  'shopping_bag': Icons.shopping_bag,
  'directions_bus': Icons.directions_bus,
  'local_gas_station': Icons.local_gas_station,
  'home': Icons.home,
  'receipt_long': Icons.receipt_long,
  'bolt': Icons.bolt,
  'wifi': Icons.wifi,
  'phone_iphone': Icons.phone_iphone,
  'local_hospital': Icons.local_hospital,
  'medication': Icons.medication,
  'school': Icons.school,
  'movie': Icons.movie,
  'sports_soccer': Icons.sports_soccer,
  'fitness_center': Icons.fitness_center,
  'pets': Icons.pets,
  'child_care': Icons.child_care,
  'flight': Icons.flight,
  'card_giftcard': Icons.card_giftcard,
  'volunteer_activism': Icons.volunteer_activism,
  'savings': Icons.savings,
  'payments': Icons.payments,
  'work': Icons.work,
  'account_balance': Icons.account_balance,
  'trending_up': Icons.trending_up,
  'add_circle': Icons.add_circle,
  'more_horiz': Icons.more_horiz,
  'circle': Icons.circle,
  // Default expense hierarchy.
  'shopping_basket': Icons.shopping_basket,
  'eco': Icons.eco,
  'local_florist': Icons.local_florist,
  'grain': Icons.grain,
  'set_meal': Icons.set_meal,
  'bakery_dining': Icons.bakery_dining,
  'egg': Icons.egg,
  'lunch_dining': Icons.lunch_dining,
  'cake': Icons.cake,
  'cookie': Icons.cookie,
  'breakfast_dining': Icons.breakfast_dining,
  'tapas': Icons.tapas,
  'local_drink': Icons.local_drink,
  'coffee': Icons.coffee,
  'emoji_food_beverage': Icons.emoji_food_beverage,
  'water_drop': Icons.water_drop,
  'restaurant_menu': Icons.restaurant_menu,
  'outdoor_grill': Icons.outdoor_grill,
  'soup_kitchen': Icons.soup_kitchen,
  'key': Icons.key,
};

/// Parses `#RRGGBB`; falls back to grey.
Color categoryColor(String hex) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return value == null ? Colors.grey : Color(0xFF000000 | value);
}

/// Localized label: system categories are translated, custom ones are
/// shown as the user typed them.
String categoryLabel(Category category, AppLocalizations l10n) {
  if (!category.isSystem) return category.name;
  final byId = systemCategoryLabel(category.id, l10n);
  if (byId != null) return byId;
  return switch (category.name) {
    'Food' => l10n.catFood,
    'Transport' => l10n.catTransport,
    'Shopping' => l10n.catShopping,
    'Bills' => l10n.catBills,
    'Health' => l10n.catHealth,
    'Entertainment' => l10n.catEntertainment,
    'Education' => l10n.catEducation,
    'Other' => l10n.catOther,
    'Salary' => l10n.catSalary,
    'Freelance' => l10n.catFreelance,
    'Gift' => l10n.catGift,
    'Other income' => l10n.catOtherIncome,
    _ => category.name,
  };
}

/// Round coloured icon for a category.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    required this.icon,
    required this.color,
    this.size = 40,
    this.dimmed = false,
    this.inverted = false,
    super.key,
  });

  final String icon;
  final String color;
  final double size;
  final bool dimmed;

  /// Draws the avatar in white, for use on an ink (selected) background.
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final base = inverted ? Colors.white : categoryColor(color);
    final c = dimmed ? base.withValues(alpha: 0.4) : base;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(size / 3),
        ),
        child: Icon(categoryIcon(icon), color: c, size: size * 0.55),
      ),
    );
  }
}

/// Compact selectable grid of categories, used by the transaction form.
/// Shows only what it is given; callers pass active categories (T27).
/// Categories with subcategories ([hasChildren]) show a small chevron;
/// [isEnabled] dims categories that only lead to subcategories.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    required this.categories,
    required this.onSelected,
    this.selectedId,
    this.hasChildren,
    this.isEnabled,
    super.key,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<Category> onSelected;
  final bool Function(Category category)? hasChildren;
  final bool Function(Category category)? isEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    bool selected(Category c) => c.id == selectedId;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in categories)
          Semantics(
            selected: c.id == selectedId,
            button: true,
            child: InkWell(
              key: Key('category.${c.id}'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => onSelected(c),
              child: Container(
                width: 76,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: selected(c)
                      ? scheme.primary
                      : scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected(c) ? scheme.primary : scheme.outlineVariant,
                  ),
                ),
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        CategoryAvatar(
                          icon: c.icon,
                          color: c.color,
                          dimmed: !(isEnabled?.call(c) ?? true),
                          inverted: selected(c),
                        ),
                        if (hasChildren?.call(c) ?? false)
                          PositionedDirectional(
                            end: -6,
                            bottom: -4,
                            child: Icon(
                              Directionality.of(context) == TextDirection.rtl
                                  ? Icons.chevron_left
                                  : Icons.chevron_right,
                              size: 18,
                              color: selected(c)
                                  ? scheme.onPrimary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      categoryLabel(c, l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: selected(c) ? scheme.onPrimary : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Hierarchical category picker: one level at a time, with the selected
/// `Food / Fruit / Apple` path and back navigation. Tapping a category
/// selects it; when it has subcategories the picker also opens them, so the
/// user can stop at the parent or go deeper.
class HierarchicalCategoryPicker extends StatelessWidget {
  const HierarchicalCategoryPicker({
    required this.categories,
    required this.browsePath,
    required this.selectedPath,
    required this.onSelected,
    required this.onBrowse,
    this.selectedId,
    this.hasChildren,
    this.isEnabled,
    super.key,
  });

  /// The current level.
  final List<Category> categories;

  /// Root-to-category path of the open level; empty at the top level.
  final List<Category> browsePath;

  /// Root-to-category path of the selection; empty when none.
  final List<Category> selectedPath;
  final String? selectedId;
  final ValueChanged<Category> onSelected;

  /// Opens another level; null is the top level.
  final ValueChanged<String?> onBrowse;
  final bool Function(Category category)? hasChildren;
  final bool Function(Category category)? isEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    String path(List<Category> p) =>
        p.map((c) => categoryLabel(c, l10n)).join(' / ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selectedPath.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              label: l10n.categoryPath,
              child: Text(
                path(selectedPath),
                key: const Key('categoryPicker.path'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        if (browsePath.isNotEmpty)
          Row(
            children: [
              IconButton(
                key: const Key('categoryPicker.back'),
                tooltip: l10n.back,
                icon: const BackButtonIcon(),
                onPressed: () => onBrowse(
                  browsePath.length > 1
                      ? browsePath[browsePath.length - 2].id
                      : null,
                ),
              ),
              Expanded(
                child: Text(
                  path(browsePath),
                  key: const Key('categoryPicker.level'),
                  style: theme.textTheme.labelLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        if (categories.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(l10n.noSubcategories),
          )
        else
          CategoryGrid(
            categories: categories,
            selectedId: selectedId,
            onSelected: onSelected,
            hasChildren: hasChildren,
            isEnabled: isEnabled,
          ),
      ],
    );
  }
}

/// Localized `Food / Fruit / Apple` path of [id] in [tree]; falls back to
/// [fallback]'s label (or an empty string) when the id is not in the tree.
String categoryPathLabel(
  CategoryTree tree,
  String id,
  AppLocalizations l10n, {
  Category? fallback,
}) {
  final path = tree.pathOf(id);
  if (path.isEmpty) {
    return fallback == null ? '' : categoryLabel(fallback, l10n);
  }
  return path.map((c) => categoryLabel(c, l10n)).join(' / ');
}
