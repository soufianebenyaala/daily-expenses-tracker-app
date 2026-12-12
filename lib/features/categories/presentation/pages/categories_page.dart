import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/core/widgets/error_view.dart';
import 'package:daily_expenses_tracker/core/widgets/loading_view.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/cubit/categories_cubit.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_error_text.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Category management (T27-T29): expense and income tabs, default and
/// custom categories, deactivation and reactivation.
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({
    required this.onCreate,
    required this.onEdit,
    super.key,
  });

  /// Opens the form for a new category of the given type.
  final ValueChanged<TransactionType> onCreate;

  /// Opens the form for an existing custom category.
  final ValueChanged<Category> onEdit;

  static const _tabs = [TransactionType.expense, TransactionType.income];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: _tabs.length,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.categories),
            bottom: TabBar(
              tabs: [
                Tab(text: l10n.expense),
                Tab(text: l10n.income),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('categories.add'),
            onPressed: () =>
                onCreate(_tabs[DefaultTabController.of(context).index]),
            icon: const Icon(Icons.add),
            label: Text(l10n.newCategory),
          ),
          body: BlocConsumer<CategoriesCubit, CategoriesState>(
            listenWhen: (a, b) => b.actionError != null,
            listener: (context, state) =>
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      categoryErrorMessage(l10n, state.actionError!),
                    ),
                  ),
                ),
            builder: (context, state) => switch (state.status) {
              CategoriesStatus.loading => const LoadingView(),
              CategoriesStatus.failure => ErrorView(
                message: l10n.unexpectedError,
              ),
              CategoriesStatus.ready => TabBarView(
                children: [
                  for (final type in _tabs)
                    _CategoryList(
                      active: state.active(type),
                      inactive: state.inactive(type),
                      onEdit: onEdit,
                    ),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({
    required this.active,
    required this.inactive,
    required this.onEdit,
  });

  final List<Category> active;
  final List<Category> inactive;
  final ValueChanged<Category> onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (active.isEmpty && inactive.isEmpty) {
      return EmptyState(title: l10n.noCategories);
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        for (final c in active) _CategoryTile(category: c, onEdit: onEdit),
        if (inactive.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Text(
              l10n.inactiveCategories,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          for (final c in inactive) _CategoryTile(category: c, onEdit: onEdit),
        ],
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onEdit});

  final Category category;
  final ValueChanged<Category> onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CategoriesCubit>();
    final c = category;
    return ListTile(
      key: Key('categoryTile.${c.id}'),
      leading: CategoryAvatar(
        icon: c.icon,
        color: c.color,
        dimmed: !c.isActive,
      ),
      title: Text(categoryLabel(c, l10n)),
      subtitle: c.isSystem ? Text(l10n.defaultCategoryBadge) : null,
      onTap: c.isSystem || !c.isActive ? null : () => onEdit(c),
      trailing: c.isSystem
          ? null
          : c.isActive
          ? IconButton(
              key: Key('categoryTile.${c.id}.deactivate'),
              tooltip: l10n.deactivate,
              icon: const Icon(Icons.archive_outlined),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await cubit.setActive(c, active: false);
                if (cubit.state.actionError == null) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.categoryDeactivated)),
                  );
                }
              },
            )
          : TextButton(
              key: Key('categoryTile.${c.id}.reactivate'),
              onPressed: () => cubit.setActive(c, active: true),
              child: Text(l10n.reactivate),
            ),
    );
  }
}
