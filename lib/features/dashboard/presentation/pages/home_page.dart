import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/core/widgets/app_card.dart';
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
            title: Text(l10n.appTitle),
            actions: const [SyncStatusButton()],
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
        _BalanceCard(balance: state.balance, money: money),
        const SizedBox(height: AppSpacing.md),
        if (totals == null)
          const SizedBox(height: 96, child: LoadingView())
        else
          _TotalsRow(totals: totals, money: money),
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
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final t in state.recent)
                  TransactionTile(
                    transaction: t,
                    category: state.categories[t.categoryId],
                    onTap: () => onOpenTransaction(t),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.money});

  final Money? balance;
  final MoneyFormatter money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final b = balance;
    return Card.filled(
      color: theme.colorScheme.primaryContainer,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.balance,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                b == null ? '…' : money.format(b),
                key: const Key('dashboard.balance'),
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalsRow extends StatelessWidget {
  const _TotalsRow({required this.totals, required this.money});

  final PeriodTotals totals;
  final MoneyFormatter money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = AppSemanticColors.of(context);
    final net = totals.net;
    Widget tile(String label, String value, Color? color, Key key) => Expanded(
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                key: key,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      spacing: AppSpacing.sm,
      children: [
        tile(
          l10n.monthIncome,
          money.format(totals.income),
          colors.income,
          const Key('dashboard.income'),
        ),
        tile(
          l10n.monthExpenses,
          money.format(totals.expenses),
          colors.expense,
          const Key('dashboard.expenses'),
        ),
        tile(
          l10n.netCashFlow,
          money.format(net),
          net.isNegative ? colors.expense : null,
          const Key('dashboard.net'),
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
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: p.isOver ? colors.expense : theme.colorScheme.primary,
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
      if (action case final a?) Flexible(child: a),
    ],
  );
}
