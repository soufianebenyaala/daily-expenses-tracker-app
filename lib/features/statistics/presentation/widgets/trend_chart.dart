import 'dart:math' as math;

import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/entities/statistics.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:material_ui/material_ui.dart';

/// Income vs expenses bars per day or month (T50). The chart itself is
/// hidden from screen readers; a summary sentence and the legend describe it.
class TrendChart extends StatelessWidget {
  const TrendChart({
    required this.points,
    required this.granularity,
    super.key,
  });

  final List<TrendPoint> points;
  final TrendGranularity granularity;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final money = MoneyFormatter(locale);
    final colors = AppSemanticColors.of(context);
    final currency = points.first.income.currency;
    final income = points.fold<int>(0, (s, p) => s + p.income.minor);
    final expenses = points.fold<int>(0, (s, p) => s + p.expenses.minor);
    final summary = l10n.trendSummary(
      money.format(Money(income, currency)),
      money.format(Money(expenses, currency)),
    );
    if (income == 0 && expenses == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Text(l10n.statsNoTrend, textAlign: TextAlign.center),
      );
    }

    // Display-only conversion to major units for the axis scale.
    final divisor = math.pow(10, currency.decimals).toDouble();
    double major(Money m) => m.minor / divisor;
    final maxY = points
        .map((p) => math.max(major(p.income), major(p.expenses)))
        .reduce(math.max);
    final monthFormat = DateFormat.MMM(locale);
    final daily = granularity == TrendGranularity.daily;
    final rodWidth = daily ? 3.0 : 10.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: summary,
          excludeSemantics: true,
          child: SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.15,
                alignment: BarChartAlignment.spaceAround,
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, _, rod, rodIndex) {
                      final p = points[group.x];
                      final value = rodIndex == 0 ? p.income : p.expenses;
                      return BarTooltipItem(
                        money.format(value),
                        const TextStyle(fontWeight: FontWeight.w600),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text(
                          NumberFormat.compact(locale: locale).format(value),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= points.length) {
                          return const SizedBox.shrink();
                        }
                        final start = points[i].start;
                        final show =
                            !daily || start.day == 1 || start.day % 5 == 0;
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            show
                                ? (daily
                                      ? '${start.day}'
                                      : monthFormat.format(start))
                                : '',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < points.length; i++)
                    BarChartGroupData(
                      x: i,
                      barsSpace: 1,
                      barRods: [
                        BarChartRodData(
                          toY: major(points[i].income),
                          color: colors.income,
                          width: rodWidth,
                        ),
                        BarChartRodData(
                          toY: major(points[i].expenses),
                          color: colors.expense,
                          width: rodWidth,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          children: [
            _Legend(color: colors.income, label: l10n.monthIncome),
            _Legend(color: colors.expense, label: l10n.monthExpenses),
          ],
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 12, height: 12, color: color),
      const SizedBox(width: AppSpacing.xs),
      Text(label),
    ],
  );
}
