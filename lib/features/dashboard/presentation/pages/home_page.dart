import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/app/theme/app_theme.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/core/widgets/app_card.dart';
import 'package:daily_expenses_tracker/core/widgets/brand.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/core/widgets/error_view.dart';
import 'package:daily_expenses_tracker/core/widgets/loading_view.dart';
import 'package:daily_expenses_tracker/core/widgets/month_selector.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_progress.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/category_rollup.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/financial_calculator.dart';
import 'package:daily_expenses_tracker/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:daily_expenses_tracker/features/sync/presentation/widgets/sync_status.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/widgets/transaction_tile.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Home dashboard (T42-T43). The add button lives in the app shell.
class HomePage extends StatelessWidget {
  const HomePage({
    required this.onSeeAll,
    required this.onOpenBudgets,
    required this.onOpenTransaction,
    super.key,
  });

  final VoidCallback onSeeAll;
  final VoidCallback onOpenBudgets;
  final ValueChanged<Transaction> onOpenTransaction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        final bloc = context.read<DashboardBloc>();
        return Scaffold(
          appBar: AppBar(
            title: AppWordmark.fromTitle(l10n.appTitle),
            actions: const [SyncStatusButton(), SizedBox(width: 8)],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: MonthSelector(
                month: state.month,
                onChanged: (m) => bloc.add(DashboardMonthChanged(m)),
              ),
            ),
          ),
          body: switch (state.status) {
            DashboardStatus.loading => const LoadingView(),
            DashboardStatus.failure => ErrorView(
              message: l10n.unexpectedError,
              retryLabel: l10n.retry,
              onRetry: () => bloc.add(const DashboardStarted()),
            ),
            DashboardStatus.noWallet => EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: l10n.noWalletTitle,
              message: l10n.noWalletMessage,
            ),
            DashboardStatus.ready => _Content(
              state: state,
              onSeeAll: onSeeAll,
              onOpenBudgets: onOpenBudgets,
              onOpenTransaction: onOpenTransaction,
            ),
          },
        );
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.state,
    required this.onSeeAll,
    required this.onOpenBudgets,
    required this.onOpenTransaction,
  });

  final DashboardState state;
  final VoidCallback onSeeAll;
  final VoidCallback onOpenBudgets;
  final ValueChanged<Transaction> onOpenTransaction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final money = MoneyFormatter.of(context);
    final totals = state.totals;
    return ListView(
      key: const Key('dashboard.list'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        96,
      ),
      children: [
        _BalanceCard(balance: state.balance, totals: totals, money: money),
        const SizedBox(height: AppSpacing.md),
        _BudgetCard(
          progress: state.budgetProgress,
          loaded: state.budgetLoaded,
          money: money,
          onOpenBudgets: onOpenBudgets,
        ),
        const SizedBox(height: AppSpacing.md),
        _SpendingCard(
          spending: state.spendingByTopCategory,
          total: totals?.expenses,
          categories: state.categories,
          money: money,
        ),
        const SizedBox(height: AppSpacing.md),
        _SectionHeader(
          title: l10n.recentTransactions,
          action: TextButton(
            key: const Key('dashboard.seeAll'),
            onPressed: onSeeAll,
            child: Text(l10n.seeAll),
          ),
        ),
        if (state.recent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              l10n.noTransactionsThisMonth,
              textAlign: TextAlign.center,
            ),
          )
        else
          for (final t in state.recent) ...[
            const DashedDivider(),
            TransactionTile(
              transaction: t,
              category: state.categories[t.categoryId],
              contentPadding: EdgeInsets.zero,
              onTap: () => onOpenTransaction(t),
            ),
          ],
      ],
    );
  }
}

/// Ink receipt card: balance with this month's income and expenses, a
/// saffron coin and a torn edge, as in the "Ledger receipt" logo.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balance,
    required this.totals,
    required this.money,
  });

  final Money? balance;
  final PeriodTotals? totals;
  final MoneyFormatter money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final b = balance;
    final t = totals;
    return Column(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.lg + 4),
          ),
          child: ColoredBox(
            color: colors.brandCard,
            child: Stack(
              children: [
                PositionedDirectional(
                  end: -26,
                  top: -26,
                  child: ExcludeSemantics(
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.accent.withValues(alpha: 0.95),
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.accentDeep,
                            width: 5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.balance,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.onBrandCardMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Padding(
                        // Keeps the amount clear of the coin.
                        padding: const EdgeInsetsDirectional.only(end: 56),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            b == null ? '…' : money.format(b),
                            key: const Key('dashboard.balance'),
                            style:
                                AppFonts.amount(theme.textTheme.headlineLarge)
                                    .copyWith(
                                      color: colors.onBrandCard,
                                      fontWeight: FontWeight.w700,
                                    ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (t == null)
                        LinearProgressIndicator(
                          color: colors.accent,
                          backgroundColor: Colors.white.withValues(alpha: 0.1),
                        )
                      else
                        _Totals(totals: t, money: money),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ReceiptEdge(color: colors.brandCard),
      ],
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.totals, required this.money});

  final PeriodTotals totals;
  final MoneyFormatter money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final net = totals.net;
    Widget tile(
      String label,
      String value,
      Color color,
      IconData icon,
      Key key,
    ) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(child: Icon(icon, size: 18, color: color)),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onBrandCardMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                key: key,
                style: AppFonts.amount(
                  theme.textTheme.titleMedium,
                ).copyWith(color: color, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 10,
          children: [
            tile(
              l10n.monthIncome,
              money.format(totals.income),
              colors.brandIncome,
              Icons.keyboard_arrow_up,
              const Key('dashboard.income'),
            ),
            tile(
              l10n.monthExpenses,
              money.format(totals.expenses),
              colors.brandExpense,
              Icons.keyboard_arrow_down,
              const Key('dashboard.expenses'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                l10n.netCashFlow,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onBrandCardMuted,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  money.format(net),
                  key: const Key('dashboard.net'),
                  style: AppFonts.amount(theme.textTheme.bodyMedium).copyWith(
                    color: net.isNegative
                        ? colors.brandExpense
                        : colors.onBrandCard,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.progress,
    required this.loaded,
    required this.money,
    required this.onOpenBudgets,
  });

  final BudgetProgress? progress;
  final bool loaded;
  final MoneyFormatter money;
  final VoidCallback onOpenBudgets;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final p = progress;
    return AppCard(
      key: const Key('dashboard.budget'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: l10n.monthlyBudget,
            action: TextButton(
              onPressed: onOpenBudgets,
              child: Text(p == null ? l10n.setBudget : l10n.seeAll),
            ),
          ),
          if (!loaded)
            const LinearProgressIndicator()
          else if (p == null)
            Text(l10n.noBudget)
          else ...[
            LinearProgressIndicator(
              value: p.fraction,
              minHeight: 10,
              borderRadius: BorderRadius.circular(999),
              color: p.isOver ? colors.expense : colors.accent,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              p.isOver
                  ? l10n.budgetOver(money.format(-p.remaining))
                  : l10n.budgetRemaining(
                      money.format(p.remaining),
                      money.format(p.limit),
                    ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: p.isOver ? colors.expense : null,
              ),
            ),
            Text(
              l10n.budgetUsedPercent((p.basisPoints ~/ 100).toString()),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _SpendingCard extends StatelessWidget {
  const _SpendingCard({
    required this.spending,
    required this.total,
    required this.categories,
    required this.money,
  });

  static const _shown = 5;

  final List<CategoryShare> spending;
  final Money? total;
  final Map<String, Category> categories;
  final MoneyFormatter money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = total;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: l10n.spendingByCategory),
          if (spending.isEmpty || t == null)
            Text(l10n.noSpending)
          else
            for (final item in spending.take(_shown))
              _SpendingRow(
                item: item,
                category: categories[item.categoryId],
                basisPoints: FinancialCalculator.basisPoints(item.amount, t),
                money: money,
              ),
        ],
      ),
    );
  }
}

class _SpendingRow extends StatelessWidget {
  const _SpendingRow({
    required this.item,
    required this.category,
    required this.basisPoints,
    required this.money,
  });

  final CategoryShare item;
  final Category? category;
  final int basisPoints;
  final MoneyFormatter money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = category;
    final color = categoryColor(c?.color ?? '#808080');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          CategoryAvatar(
            icon: c?.icon ?? 'circle',
            color: c?.color ?? '#808080',
            size: 32,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c == null ? '' : categoryLabel(c, l10n),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(money.format(item.amount)),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                LinearProgressIndicator(
                  value: (basisPoints / 10000).clamp(0, 1).toDouble(),
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
      if (action case final a?)
        Flexible(
          child: Align(alignment: AlignmentDirectional.centerEnd, child: a),
        ),
    ],
  );
}
