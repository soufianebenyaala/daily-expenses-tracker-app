import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/core/widgets/error_view.dart';
import 'package:daily_expenses_tracker/core/widgets/loading_view.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/cubit/categories_cubit.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_error_text.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_tree_sheet.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Category management (T27-T29, hierarchy): expense and income tabs, each
/// an expandable tree of default and custom categories. Subcategories can
/// be added under any active category; custom categories can be edited,
/// moved, deactivated, reactivated and safely deleted.
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({
    required this.onCreate,
    required this.onEdit,
    this.onAddSubcategory,
    super.key,
  });

  /// Opens the form for a new top-level category of the given type.
  final ValueChanged<TransactionType> onCreate;

  /// Opens the form for an existing custom category.
  final ValueChanged<Category> onEdit;

  /// Opens the form for a new subcategory under the given parent.
  final ValueChanged<Category>? onAddSubcategory;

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
            listenWhen: (a, b) => b.actionError != null || b.lastAction != null,
            listener: (context, state) {
              final error = state.actionError;
              final text = error != null
                  ? categoryErrorMessage(l10n, error)
                  : switch (state.lastAction!) {
                      CategoryAction.moved => l10n.categoryMoved,
                      CategoryAction.deleted => l10n.categoryDeleted,
                    };
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(text)));
            },
            builder: (context, state) => switch (state.status) {
              CategoriesStatus.loading => const LoadingView(),
              CategoriesStatus.failure => ErrorView(
                message: l10n.unexpectedError,
              ),
              CategoriesStatus.ready => TabBarView(
                children: [
                  for (final type in _tabs)
                    _CategoryTreeList(
                      state: state,
                      type: type,
                      onEdit: onEdit,
                      onAddSubcategory: onAddSubcategory,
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

class _CategoryTreeList extends StatelessWidget {
  const _CategoryTreeList({
    required this.state,
    required this.type,
    required this.onEdit,
    required this.onAddSubcategory,
  });

  final CategoriesState state;
  final TransactionType type;
  final ValueChanged<Category> onEdit;
  final ValueChanged<Category>? onAddSubcategory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rows = state.visibleRows(type);
    if (rows.isEmpty) return EmptyState(title: l10n.noCategories);
    final tree = state.tree;
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        for (final row in rows)
          _CategoryTile(
            entry: row,
            subcategories: tree.childrenOf(row.category.id).length,
            expanded: state.expanded.contains(row.category.id),
            onEdit: onEdit,
            onAddSubcategory: onAddSubcategory,
          ),
      ],
    );
  }
}

enum _MenuAction { addSubcategory, edit, move, delete }

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.entry,
    required this.subcategories,
    required this.expanded,
    required this.onEdit,
    required this.onAddSubcategory,
  });

  final CategoryTreeEntry entry;
  final int subcategories;
  final bool expanded;
  final ValueChanged<Category> onEdit;
  final ValueChanged<Category>? onAddSubcategory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CategoriesCubit>();
    final c = entry.category;
    final label = categoryLabel(c, l10n);
    final details = [
      if (c.isSystem) l10n.defaultCategoryBadge,
      if (!c.isActive) l10n.inactiveCategories,
      if (subcategories > 0) l10n.subcategoryCount(subcategories),
    ];
    final menu = <_MenuAction>[
      if (c.isActive && onAddSubcategory != null) _MenuAction.addSubcategory,
      if (!c.isSystem && c.isActive) _MenuAction.edit,
      if (!c.isSystem) _MenuAction.move,
      if (!c.isSystem) _MenuAction.delete,
    ];
    return ListTile(
      key: Key('categoryTile.${c.id}'),
      contentPadding: EdgeInsetsDirectional.only(
        start: AppSpacing.md + entry.depth * AppSpacing.lg,
        end: AppSpacing.xs,
      ),
      leading: CategoryAvatar(
        icon: c.icon,
        color: c.color,
        dimmed: !c.isActive,
      ),
      title: Text(label),
      subtitle: details.isEmpty ? null : Text(details.join(' · ')),
      onTap: !c.isSystem && c.isActive
          ? () => onEdit(c)
          : entry.hasChildren
          ? () => cubit.toggleExpanded(c.id)
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (entry.hasChildren)
            IconButton(
              key: Key('categoryTile.${c.id}.expand'),
              tooltip: expanded
                  ? l10n.collapseCategory(label)
                  : l10n.expandCategory(label),
              icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
              onPressed: () => cubit.toggleExpanded(c.id),
            ),
          if (!c.isSystem && c.isActive)
            IconButton(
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
            ),
          if (!c.isSystem && !c.isActive)
            TextButton(
              key: Key('categoryTile.${c.id}.reactivate'),
              onPressed: () => cubit.setActive(c, active: true),
              child: Text(l10n.reactivate),
            ),
          if (menu.isNotEmpty)
            PopupMenuButton<_MenuAction>(
              key: Key('categoryTile.${c.id}.menu'),
              tooltip: l10n.moreActions,
              onSelected: (action) => switch (action) {
                _MenuAction.addSubcategory => onAddSubcategory?.call(c),
                _MenuAction.edit => onEdit(c),
                _MenuAction.move => _move(context, c),
                _MenuAction.delete => _delete(context, c),
              },
              itemBuilder: (_) => [
                for (final action in menu)
                  PopupMenuItem(
                    key: Key('categoryMenu.${action.name}'),
                    value: action,
                    child: Text(switch (action) {
                      _MenuAction.addSubcategory => l10n.addSubcategory,
                      _MenuAction.edit => l10n.edit,
                      _MenuAction.move => l10n.moveCategory,
                      _MenuAction.delete => l10n.deleteCategory,
                    }),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _move(BuildContext context, Category c) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CategoriesCubit>();
    final choice = await showCategoryTreeSheet(
      context,
      title: l10n.moveCategory,
      entries: cubit.moveTargets(c),
      selectedId: c.parentId,
      noneLabel: l10n.noParentCategory,
    );
    if (choice == null || choice.categoryId == c.parentId) return;
    await cubit.move(c, choice.categoryId);
  }

  Future<void> _delete(BuildContext context, Category c) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CategoriesCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final impact = await cubit.deletionImpact(c);
    if (!context.mounted) return;
    if (impact == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.unexpectedError)));
      return;
    }
    if (!impact.canDelete) {
      await _explainBlocked(context, c, impact);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteCategory),
        content: Text(l10n.deleteCategoryConfirm(categoryLabel(c, l10n))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('categoryDelete.confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok ?? false) await cubit.delete(c);
  }

  Future<void> _explainBlocked(
    BuildContext context,
    Category c,
    CategoryDeletionImpact impact,
  ) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CategoriesCubit>();
    final deactivate = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('categoryDelete.blocked'),
        title: Text(l10n.cannotDeleteCategoryTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            if (impact.subcategories > 0)
              Text(l10n.deleteBlockedSubcategories(impact.subcategories)),
            if (impact.transactions > 0)
              Text(l10n.deleteBlockedTransactions(impact.transactions)),
            if (impact.budgets > 0)
              Text(l10n.deleteBlockedBudgets(impact.budgets)),
            Text(l10n.deleteBlockedHint),
          ],
        ),
        actions: [
          TextButton(
            key: const Key('categoryDelete.dismiss'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.gotIt),
          ),
          if (c.isActive)
            FilledButton(
              key: const Key('categoryDelete.deactivate'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.deactivate),
            ),
        ],
      ),
    );
    if (deactivate ?? false) await cubit.setActive(c, active: false);
  }
}
