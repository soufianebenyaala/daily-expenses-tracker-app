import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/core/widgets/brand.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/core/widgets/error_view.dart';
import 'package:daily_expenses_tracker/core/widgets/loading_view.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/bloc/transactions_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/widgets/delete_confirmation.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/widgets/transaction_filter_sheet.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/widgets/transaction_tile.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Transaction history (T35) with search and filters (T36). Tap to edit,
/// swipe to delete after confirmation (T38).
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({required this.onOpen, super.key});

  /// Opens the edit form for a transaction.
  final ValueChanged<Transaction> onOpen;

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilters(TransactionsState state) async {
    final bloc = context.read<TransactionsBloc>();
    final categories = state.categories.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final result = await showTransactionFilterSheet(
      context,
      current: state.filter,
      categories: categories,
    );
    if (result != null) bloc.add(TransactionsFilterChanged(result));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<TransactionsBloc, TransactionsState>(
      listenWhen: (a, b) => b.deleteFailed && !a.deleteFailed,
      listener: (context, state) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.unexpectedError))),
      builder: (context, state) {
        final bloc = context.read<TransactionsBloc>();
        final filter = state.filter;
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.tabTransactions),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SearchBar(
                        key: const Key('transactions.search'),
                        controller: _search,
                        hintText: l10n.searchTransactions,
                        leading: const Icon(Icons.search),
                        elevation: const WidgetStatePropertyAll(0),
                        onChanged: (v) =>
                            bloc.add(TransactionsSearchChanged(v)),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton.filledTonal(
                      key: const Key('transactions.filters'),
                      tooltip: l10n.filters,
                      icon: Badge(
                        isLabelVisible:
                            filter.hasDateRange ||
                            filter.type != null ||
                            filter.categoryId != null,
                        child: const Icon(Icons.tune),
                      ),
                      onPressed: () => _openFilters(state),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              if (!filter.isEmpty)
                _ActiveFilters(
                  state: state,
                  onClear: () {
                    _search.clear();
                    bloc.add(const TransactionsFiltersCleared());
                  },
                ),
              Expanded(
                child: switch (state.status) {
                  TransactionsStatus.loading => const LoadingView(),
                  TransactionsStatus.failure => ErrorView(
                    message: l10n.unexpectedError,
                    retryLabel: l10n.retry,
                    onRetry: () => bloc.add(const TransactionsStarted()),
                  ),
                  TransactionsStatus.ready when state.transactions.isEmpty =>
                    filter.isEmpty
                        ? EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: l10n.noTransactions,
                            message: l10n.noTransactionsHint,
                          )
                        : EmptyState(
                            icon: Icons.search_off,
                            title: l10n.noMatchingTransactions,
                          ),
                  TransactionsStatus.ready => _History(
                    state: state,
                    onOpen: widget.onOpen,
                  ),
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.state, required this.onClear});

  final TransactionsState state;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final f = state.filter;
    final category = f.categoryId == null
        ? null
        : state.categories[f.categoryId];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          if (f.type != null)
            Chip(
              label: Text(
                f.type == TransactionType.income ? l10n.income : l10n.expense,
              ),
            ),
          if (category != null)
            Chip(
              label: Text(
                categoryPathLabel(
                  CategoryTree(state.categories.values),
                  category.id,
                  l10n,
                  fallback: category,
                ),
              ),
            ),
          if (f.hasDateRange) Chip(label: Text(dateRangeLabel(context, f))),
          ActionChip(
            key: const Key('transactions.clearFilters'),
            avatar: const Icon(Icons.clear, size: 18),
            label: Text(l10n.clearFilters),
            onPressed: onClear,
          ),
        ],
      ),
    );
  }
}

/// Newest first, grouped under local-day headers.
class _History extends StatelessWidget {
  const _History({required this.state, required this.onOpen});

  final TransactionsState state;
  final ValueChanged<Transaction> onOpen;

  String _dayLabel(BuildContext context, DateTime day) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return l10n.today;
    if (day == DateTime(today.year, today.month, today.day - 1)) {
      return l10n.yesterday;
    }
    return DateFormatter(
      Localizations.localeOf(context).toString(),
    ).mediumDate(day);
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TransactionsBloc>();
    final theme = Theme.of(context);
    final paper = theme.colorScheme.surfaceContainerLowest;
    // Each local day is one receipt: a card with dashed rows and a torn edge.
    final days = <(DateTime, List<Transaction>)>[];
    for (final t in state.transactions) {
      final local = t.occurredAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      if (days.isEmpty || days.last.$1 != day) days.add((day, []));
      days.last.$2.add(t);
    }
    final items = <Widget>[];
    for (final (day, transactions) in days) {
      items.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            0,
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadii.lg),
                ),
                child: Material(
                  color: paper,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          14,
                          AppSpacing.md,
                          6,
                        ),
                        child: Semantics(
                          header: true,
                          child: Text(
                            _dayLabel(context, day),
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                      ),
                      for (final t in transactions) ...[
                        const DashedDivider(),
                        _row(context, bloc, t),
                      ],
                    ],
                  ),
                ),
              ),
              ReceiptEdge(color: paper, height: 10),
            ],
          ),
        ),
      );
    }
    return ListView(
      key: const Key('transactions.list'),
      padding: const EdgeInsets.only(bottom: 96),
      children: items,
    );
  }

  Widget _row(BuildContext context, TransactionsBloc bloc, Transaction t) =>
      Dismissible(
        key: ValueKey('transaction.${t.id}'),
        direction: DismissDirection.endToStart,
        background: ColoredBox(
          color: Theme.of(context).colorScheme.errorContainer,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
        ),
        confirmDismiss: (_) => confirmDeleteTransaction(context),
        onDismissed: (_) => bloc.add(TransactionsDeleteRequested(t.id)),
        child: TransactionTile(
          transaction: t,
          category: state.categories[t.categoryId],
          onTap: () => onOpen(t),
        ),
      );
}
