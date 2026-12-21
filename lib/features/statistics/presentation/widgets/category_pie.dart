import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/category_rollup.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/financial_calculator.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

/// Expense distribution by category (T50): a donut chart plus a legend
/// that carries the exact amounts and percentages for screen readers.
/// Slices that contain subcategories can be opened with [onDrillDown].
class CategoryPie extends StatelessWidget {
  const CategoryPie({
    required this.breakdown,
    required this.categories,
    this.onDrillDown,
    super.key,
  });

  final List<CategoryShare> breakdown;
  final Map<String, Category> categories;
  final ValueChanged<String>? onDrillDown;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final money = MoneyFormatter.of(context);
    final locale = Localizations.localeOf(context).toString();
    final total = breakdown.fold<int>(0, (sum, c) => sum + c.amount.minor);
    final currency = breakdown.first.amount.currency;
    final totalMoney = Money(total, currency);
    String label(CategoryShare c) {
      final category = categories[c.categoryId];
      final name = category == null ? '' : categoryLabel(category, l10n);
      return c.isDirect ? l10n.categoryDirectAmount(name) : name;
    }

    String percent(CategoryShare c) {
      final bp = FinancialCalculator.basisPoints(c.amount, totalMoney);
      return '${bp ~/ 100}';
    }

    // Locale-aware percent sign (display only; the semantics label uses
    // the translated sentence).
    String percentText(CategoryShare c) {
      final bp = FinancialCalculator.basisPoints(c.amount, totalMoney);
      return NumberFormat.percentPattern(locale).format((bp ~/ 100) / 100);
    }

    return Column(
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 56,
                    sections: [
                      for (final c in breakdown)
                        PieChartSectionData(
                          // Display only: proportions, never stored money.
                          value: c.amount.minor.toDouble(),
                          color: categoryColor(
                            categories[c.categoryId]?.color ?? '#808080',
                          ),
                          radius: 36,
                          showTitle: false,
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl * 2),
                  child: FittedBox(
                    child: Text(
                      money.format(totalMoney),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final c in breakdown)
          Semantics(
            label: l10n.categoryShare(
              label(c),
              money.format(c.amount),
              percent(c),
            ),
            button: c.canDrillDown && onDrillDown != null,
            excludeSemantics: true,
            child: InkWell(
              key: Key(
                'stats.slice.${c.categoryId}${c.isDirect ? '.direct' : ''}',
              ),
              onTap: c.canDrillDown && onDrillDown != null
                  ? () => onDrillDown!(c.categoryId)
                  : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: categoryColor(
                          categories[c.categoryId]?.color ?? '#808080',
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    // Wraps onto two lines with large text instead of
                    // overflowing (T63).
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: AppSpacing.md,
                        children: [
                          Text(label(c)),
                          Text(
                            '${percentText(c)} · ${money.format(c.amount)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    if (c.canDrillDown && onDrillDown != null)
                      const Icon(Icons.chevron_right, size: 20),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
