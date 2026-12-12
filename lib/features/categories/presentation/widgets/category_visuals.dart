import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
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
    super.key,
  });

  final String icon;
  final String color;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final base = categoryColor(color);
    final c = dimmed ? base.withValues(alpha: 0.4) : base;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.18),
          shape: BoxShape.circle,
        ),
        child: Icon(categoryIcon(icon), color: c, size: size * 0.55),
      ),
    );
  }
}

/// Compact selectable grid of categories, used by the transaction form.
/// Shows only what it is given; callers pass active categories (T27).
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    required this.categories,
    required this.onSelected,
    this.selectedId,
    super.key,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<Category> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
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
              borderRadius: BorderRadius.circular(12),
              onTap: () => onSelected(c),
              child: Container(
                width: 76,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: c.id == selectedId
                        ? scheme.primary
                        : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    CategoryAvatar(icon: c.icon, color: c.color),
                    const SizedBox(height: 4),
                    Text(
                      categoryLabel(c, l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall,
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
