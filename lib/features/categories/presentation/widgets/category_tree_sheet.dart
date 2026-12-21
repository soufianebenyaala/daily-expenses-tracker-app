import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Result of [showCategoryTreeSheet]: the chosen id, or null for the
/// "none" option. Dismissing the sheet returns no result at all.
class CategoryChoice {
  const CategoryChoice(this.categoryId);

  final String? categoryId;
}

/// Bottom sheet listing [entries] as an indented hierarchy, used to choose
/// a parent category, a move target or a budget category. With [noneLabel]
/// a first option chooses no category (for example "top level").
Future<CategoryChoice?> showCategoryTreeSheet(
  BuildContext context, {
  required String title,
  required List<CategoryTreeEntry> entries,
  String? selectedId,
  String? noneLabel,
}) => showModalBottomSheet<CategoryChoice>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.6,
    maxChildSize: 0.95,
    builder: (context, controller) => _TreeList(
      controller: controller,
      title: title,
      entries: entries,
      selectedId: selectedId,
      noneLabel: noneLabel,
    ),
  ),
);

class _TreeList extends StatelessWidget {
  const _TreeList({
    required this.controller,
    required this.title,
    required this.entries,
    required this.selectedId,
    required this.noneLabel,
  });

  final ScrollController controller;
  final String title;
  final List<CategoryTreeEntry> entries;
  final String? selectedId;
  final String? noneLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final none = noneLabel;
    return ListView(
      controller: controller,
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (none != null)
          ListTile(
            key: const Key('categoryTree.none'),
            leading: const Icon(Icons.vertical_align_top),
            title: Text(none),
            selected: selectedId == null,
            trailing: selectedId == null
                ? Icon(Icons.check, color: scheme.primary)
                : null,
            onTap: () => Navigator.of(context).pop(const CategoryChoice(null)),
          ),
        for (final e in entries)
          ListTile(
            key: Key('categoryTree.${e.category.id}'),
            contentPadding: EdgeInsetsDirectional.only(
              start: AppSpacing.md + e.depth * AppSpacing.lg,
              end: AppSpacing.md,
            ),
            leading: CategoryAvatar(
              icon: e.category.icon,
              color: e.category.color,
              size: 32,
              dimmed: !e.category.isActive,
            ),
            title: Text(categoryLabel(e.category, l10n)),
            selected: e.category.id == selectedId,
            trailing: e.category.id == selectedId
                ? Icon(Icons.check, color: scheme.primary)
                : null,
            onTap: () =>
                Navigator.of(context).pop(CategoryChoice(e.category.id)),
          ),
      ],
    );
  }
}
