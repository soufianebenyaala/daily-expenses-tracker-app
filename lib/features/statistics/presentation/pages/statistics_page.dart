import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/core/widgets/app_card.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/core/widgets/error_view.dart';
import 'package:daily_expenses_tracker/core/widgets/loading_view.dart';
import 'package:daily_expenses_tracker/core/widgets/month_selector.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/entities/statistics.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/bloc/statistics_bloc.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/widgets/category_pie.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/widgets/trend_chart.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Statistics (T50-T51): category distribution, income vs expenses and a
/// comparison with the previous month.
class StatisticsPage extends StatelessWidget {
  const StatisticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<StatisticsBloc, StatisticsState>(
      builder: (context, state) {
        final bloc = context.read<StatisticsBloc>();
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.tabStatistics),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: MonthSelector(
                month: state.month,
                onChanged: (m) => bloc.add(StatisticsMonthChanged(m)),
              ),
            ),
          ),
          body: switch (state.status) {
            StatisticsStatus.loading => const LoadingView(),
            StatisticsStatus.failure => ErrorView(
              message: l10n.unexpectedError,
              retryLabel: l10n.retry,
              onRetry: () => bloc.add(const StatisticsStarted()),
            ),
            StatisticsStatus.noWallet => EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: l10n.noWalletTitle,
              message: l10n.noWalletMessage,
            ),
            StatisticsStatus.ready => _Content(state: state),
          },
        );
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.state});

  final StatisticsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<StatisticsBloc>();
    final breakdown = state.levelBreakdown;
    final focusedPath = state.focusedPath;
    final trend = state.trend;
    final title = Theme.of(context).textTheme.titleMedium;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (state.comparison case final comparison?)
          _ComparisonCard(comparison: comparison),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.statsCategoryDistribution, style: title),
              ),
              if (focusedPath.isNotEmpty)
                Row(
                  children: [
                    IconButton(
                      key: const Key('stats.drillUp'),
                      tooltip: l10n.back,
                      icon: const BackButtonIcon(),
                      onPressed: () => bloc.add(
                        StatisticsCategoryFocused(
                          focusedPath.length > 1
                              ? focusedPath[focusedPath.length - 2].id
                              : null,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        focusedPath
                            .map((c) => categoryLabel(c, l10n))
                            .join(' / '),
                        key: const Key('stats.drillPath'),
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.md),
              if (breakdown == null)
                const SizedBox(height: 120, child: LoadingView())
              else if (breakdown.isEmpty)
                Text(l10n.noSpending)
              else ...[
                CategoryPie(
                  breakdown: breakdown,
                  categories: state.categories,
                  onDrillDown: (id) => bloc.add(StatisticsCategoryFocused(id)),
                ),
                if (breakdown.any((s) => s.canDrillDown))
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      l10n.statsDrillDownHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.statsIncomeVsExpenses, style: title),
              ),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<TrendGranularity>(
                key: const Key('stats.granularity'),
                segments: [
                  ButtonSegment(
                    value: TrendGranularity.daily,
                    label: Text(l10n.statsDaily),
                  ),
                  ButtonSegment(
                    value: TrendGranularity.monthly,
                    label: Text(l10n.statsMonthly),
                  ),
                ],
                selected: {state.granularity},
                onSelectionChanged: (s) =>
                    bloc.add(StatisticsGranularityChanged(s.first)),
              ),
              const SizedBox(height: AppSpacing.md),
              if (trend == null)
                const SizedBox(height: 120, child: LoadingView())
              else
                TrendChart(points: trend, granularity: state.granularity),
            ],
          ),
        ),
      ],
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  const _ComparisonCard({required this.comparison});

  final MonthComparison comparison;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppSemanticColors.of(context);
    final money = MoneyFormatter.of(context);
    final c = comparison;
    final percent = '${(c.changeBasisPoints ?? 0) ~/ 100}';
    final diff = money.format(
      c.difference.isNegative ? -c.difference : c.difference,
    );
    final (text, icon, color) = switch (c.direction) {
      ChangeDirection.increased => (
        l10n.comparisonIncreased(percent, diff),
        Icons.trending_up,
        colors.brandExpense,
      ),
      ChangeDirection.decreased => (
        l10n.comparisonDecreased(percent, diff),
        Icons.trending_down,
        colors.brandIncome,
      ),
      ChangeDirection.unchanged => (
        l10n.comparisonUnchanged,
        Icons.trending_flat,
        colors.accent,
      ),
      ChangeDirection.noPrevious => (
        l10n.comparisonNoPrevious,
        Icons.info_outline,
        colors.accent,
      ),
    };
    final theme = Theme.of(context);
    // Ink highlight card, like the balance card on Home.
    return Container(
      key: const Key('stats.comparison'),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: colors.brandCard,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.statsVsLastMonth,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onBrandCardMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  key: const Key('stats.comparisonText'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onBrandCard,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
