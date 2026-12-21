import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/core/widgets/app_button.dart';
import 'package:daily_expenses_tracker/core/widgets/app_card.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/core/widgets/error_view.dart';
import 'package:daily_expenses_tracker/core/widgets/loading_view.dart';
import 'package:daily_expenses_tracker/core/widgets/month_selector.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/budget_progress.dart';
import 'package:daily_expenses_tracker/features/budgets/presentation/cubit/budgets_cubit.dart';
import 'package:daily_expenses_tracker/features/budgets/presentation/widgets/budget_amount_sheet.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_tree_sheet.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Monthly overall budget (T47): spent, remaining and progress, with
/// month navigation and create/edit/remove.
class BudgetsPage extends StatelessWidget {
  const BudgetsPage({super.key});

  Future<void> _edit(BuildContext context, BudgetsState state) {
    final cubit = context.read<BudgetsCubit>();
    final l10n = AppLocalizations.of(context);
    final monthLabel = DateFormatter(
      Localizations.localeOf(context).toString(),
    ).monthYear(state.month.start);
    return showBudgetAmountSheet(
      context,
      title: l10n.budgetForMonth(monthLabel),
      currency: state.wallet!.currency,
      initial: state.overview?.budget?.amount,
      onSave: cubit.save,
    );
  }

  Future<void> _remove(BuildContext context) async {
    final cubit = context.read<BudgetsCubit>();
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.removeBudget),
        content: Text(l10n.removeBudgetMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('budget.confirmRemove'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.remove),
          ),
        ],
      ),
    );
    if (ok ?? false) await cubit.remove();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<BudgetsCubit, BudgetsState>(
      listenWhen: (a, b) =>
          b.lastAction != null || (b.actionFailed && !a.actionFailed),
      listener: (context, state) {
        final message = state.actionFailed
            ? l10n.unexpectedError
            : state.lastAction == BudgetAction.saved
            ? l10n.budgetSaved
            : l10n.budgetRemoved;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      },
      builder: (context, state) {
        final cubit = context.read<BudgetsCubit>();
        final overview = state.overview;
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.tabBudgets),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: MonthSelector(
                month: state.month,
                onChanged: cubit.monthChanged,
              ),
            ),
          ),
          body: switch (state.status) {
            BudgetsStatus.loading => const LoadingView(),
            BudgetsStatus.failure => ErrorView(
              message: l10n.unexpectedError,
              retryLabel: l10n.retry,
              onRetry: cubit.start,
            ),
            BudgetsStatus.noWallet => EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: l10n.noWalletTitle,
              message: l10n.noWalletMessage,
            ),
            BudgetsStatus.ready when overview == null => const LoadingView(),
            BudgetsStatus.ready => ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (overview!.progress == null)
                  _NoBudget(
                    spent: overview.spent,
                    onSet: () => _edit(context, state),
                  )
                else
                  _BudgetDetails(
                    progress: overview.progress!,
                    onEdit: () => _edit(context, state),
                    onRemove: () => _remove(context),
                  ),
                if (cubit.supportsCategoryBudgets) ...[
                  const SizedBox(height: AppSpacing.xl),
                  _CategoryBudgets(state: state),
                ],
              ],
            ),
          },
        );
      },
    );
  }
}

class _NoBudget extends StatelessWidget {
  const _NoBudget({required this.spent, required this.onSet});

  final Money spent;
  final VoidCallback onSet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final money = MoneyFormatter.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.savings_outlined,
              size: 56,
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.noBudgetTitle,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${l10n.noBudgetMessage}\n\n'
            '${l10n.spentThisMonth(money.format(spent))}',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            key: const Key('budget.set'),
            label: l10n.setBudget,
            expand: false,
            onPressed: onSet,
          ),
        ],
      ),
    );
  }
}

class _BudgetDetails extends StatelessWidget {
  const _BudgetDetails({
    required this.progress,
    required this.onEdit,
    required this.onRemove,
  });

  final BudgetProgress progress;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final money = MoneyFormatter.of(context);
    final p = progress;
    final barColor = p.isOver ? colors.expense : theme.colorScheme.primary;
    Widget figure(String label, String value, Key key, {Color? color}) =>
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelLarge),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  key: key,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.budgetUsedPercent((p.basisPoints ~/ 100).toString()),
                key: const Key('budget.percent'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: barColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(
                value: p.fraction,
                minHeight: 12,
                color: barColor,
                borderRadius: BorderRadius.circular(6),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                spacing: AppSpacing.sm,
                children: [
                  figure(
                    l10n.budgetSpent,
                    money.format(p.spent),
                    const Key('budget.spent'),
                  ),
                  figure(
                    p.isOver ? l10n.overBudgetBy : l10n.budgetRemainingLabel,
                    money.format(p.isOver ? -p.remaining : p.remaining),
                    const Key('budget.remaining'),
                    color: p.isOver ? colors.expense : colors.income,
                  ),
                  figure(
                    l10n.budgetLimit,
                    money.format(p.limit),
                    const Key('budget.limit'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          key: const Key('budget.edit'),
          label: l10n.editBudget,
          icon: Icons.edit_outlined,
          onPressed: onEdit,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          key: const Key('budget.remove'),
          label: l10n.removeBudget,
          icon: Icons.delete_outline,
          variant: AppButtonVariant.text,
          onPressed: onRemove,
        ),
      ],
    );
  }
}

/// Category budgets of the month (any hierarchy level). A parent's budget
/// counts its subcategories too.
class _CategoryBudgets extends StatelessWidget {
  const _CategoryBudgets({required this.state});

  final BudgetsState state;

  String _monthLabel(BuildContext context) => DateFormatter(
    Localizations.localeOf(context).toString(),
  ).monthYear(state.month.start);

  Future<void> _editAmount(
    BuildContext context,
    String categoryId,
    Money? initial,
  ) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<BudgetsCubit>();
    final tree = CategoryTree(state.categories);
    return showBudgetAmountSheet(
      context,
      title: l10n.categoryBudgetTitle(
        categoryPathLabel(tree, categoryId, l10n),
        _monthLabel(context),
      ),
      currency: state.wallet!.currency,
      initial: initial,
      onSave: (amount) => cubit.saveCategoryBudget(categoryId, amount),
    );
  }

  Future<void> _add(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final options = state.budgetCategoryOptions;
    final choice = await showCategoryTreeSheet(
      context,
      title: l10n.selectCategory,
      entries: options,
    );
    final id = choice?.categoryId;
    if (id == null || !context.mounted) return;
    final category = options
        .where((e) => e.category.id == id)
        .firstOrNull
        ?.category;
    if (category == null || !category.isActive) return;
    await _editAmount(context, id, null);
  }

  Future<void> _remove(BuildContext context, String categoryId) async {
    final cubit = context.read<BudgetsCubit>();
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.removeBudget),
        content: Text(l10n.removeBudgetMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('categoryBudget.confirmRemove'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.remove),
          ),
        ],
      ),
    );
    if (ok ?? false) await cubit.removeCategoryBudget(categoryId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = AppSemanticColors.of(context);
    final money = MoneyFormatter.of(context);
    final budgets = state.categoryBudgets;
    final tree = CategoryTree(state.categories);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.categoryBudgets, style: theme.textTheme.titleMedium),
        ),
        Text(l10n.categoryBudgetsHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: AppSpacing.sm),
        if (budgets == null)
          const SizedBox(height: 80, child: LoadingView())
        else if (budgets.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(l10n.noCategoryBudgets),
          )
        else
          for (final p in budgets)
            AppCard(
              key: Key('categoryBudget.${p.budget.categoryId}'),
              child: InkWell(
                onTap: () =>
                    _editAmount(context, p.budget.categoryId!, p.limit),
                child: Row(
                  children: [
                    CategoryAvatar(
                      icon: p.category?.icon ?? 'circle',
                      color: p.category?.color ?? '#808080',
                      size: 32,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            categoryPathLabel(
                              tree,
                              p.budget.categoryId!,
                              l10n,
                              fallback: p.category,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          LinearProgressIndicator(
                            value: p.fraction,
                            color: p.isOver
                                ? colors.expense
                                : theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.spentOfLimit(
                              money.format(p.spent),
                              money.format(p.limit),
                            ),
                            key: Key(
                              'categoryBudget.${p.budget.categoryId}.spent',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: p.isOver ? colors.expense : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: Key('categoryBudget.${p.budget.categoryId}.remove'),
                      tooltip: l10n.removeBudget,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _remove(context, p.budget.categoryId!),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          key: const Key('budget.addCategory'),
          label: l10n.addCategoryBudget,
          icon: Icons.add,
          variant: AppButtonVariant.text,
          onPressed: state.budgetCategoryOptions.isEmpty
              ? null
              : () => _add(context),
        ),
      ],
    );
  }
}
