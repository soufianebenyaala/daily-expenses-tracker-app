import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/widgets/preferences_section.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the filter sheet; resolves to the new filter, or null if dismissed.
Future<TransactionFilter?> showTransactionFilterSheet(
  BuildContext context, {
  required TransactionFilter current,
  required List<Category> categories,
}) => showModalBottomSheet<TransactionFilter>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _FilterSheet(current: current, categories: categories),
);

/// Text for an active date range: first and last local day.
String dateRangeLabel(BuildContext context, TransactionFilter f) {
  final dates = DateFormatter(Localizations.localeOf(context).toString());
  final l10n = AppLocalizations.of(context);
  final start = f.start;
  final end = f.end;
  if (start == null || end == null) return l10n.anyDate;
  final last = DateTime(end.year, end.month, end.day - 1);
  return l10n.dateRangeValue(dates.mediumDate(start), dates.mediumDate(last));
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.current, required this.categories});

  final TransactionFilter current;
  final List<Category> categories;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late TransactionFilter _filter = widget.current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final type = _filter.type;
    // Indented hierarchy; a parent also matches its subcategories.
    final tree = CategoryTree(widget.categories);
    final options = tree.flatten(type: type);
    final selectedCategory =
        options.any((e) => e.category.id == _filter.categoryId)
        ? _filter.categoryId
        : null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.filters, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<TransactionType?>(
            key: const Key('filters.type'),
            segments: [
              ButtonSegment(value: null, label: Text(l10n.allTypes)),
              ButtonSegment(
                value: TransactionType.expense,
                label: Text(l10n.expense),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text(l10n.income),
              ),
            ],
            selected: {type},
            onSelectionChanged: (s) => setState(
              () => _filter = _filter.copyWith(type: () => s.first),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String?>(
            key: ValueKey('filters.category.$type'),
            initialValue: selectedCategory,
            decoration: InputDecoration(labelText: l10n.transactionCategory),
            isExpanded: true,
            selectedItemBuilder: (context) => [
              Text(l10n.allCategories),
              for (final e in options)
                Text(
                  categoryPathLabel(tree, e.category.id, l10n),
                  overflow: TextOverflow.ellipsis,
                ),
            ],
            items: [
              DropdownMenuItem(child: Text(l10n.allCategories)),
              for (final e in options)
                DropdownMenuItem(
                  value: e.category.id,
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: e.depth * AppSpacing.md,
                    ),
                    child: Text(categoryLabel(e.category, l10n)),
                  ),
                ),
            ],
            onChanged: (id) => setState(
              () => _filter = _filter.copyWith(categoryId: () => id),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('filters.dateRange'),
            icon: const Icon(Icons.date_range),
            label: Text(dateRangeLabel(context, _filter)),
            onPressed: () async {
              final now = DateTime.now();
              final start = _filter.start;
              final end = _filter.end;
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2000),
                lastDate: DateTime(now.year + 1, 12, 31),
                helpText: l10n.dateRange,
                initialDateRange: start != null && end != null
                    ? DateTimeRange(
                        start: start,
                        end: DateTime(end.year, end.month, end.day - 1),
                      )
                    : null,
              );
              if (picked == null) return;
              final days = TransactionFilter.localDays(
                picked.start,
                picked.end,
              );
              setState(
                () => _filter = _filter.copyWith(
                  start: () => days.start,
                  end: () => days.end,
                ),
              );
            },
          ),
          TextButton.icon(
            key: const Key('filters.thisWeek'),
            icon: const Icon(Icons.calendar_view_week_outlined),
            label: Text(l10n.thisWeek),
            onPressed: () {
              final start = startOfWeek(
                DateTime.now(),
                firstDayOfWeekOf(context),
              );
              setState(
                () => _filter = _filter.copyWith(
                  start: () => start,
                  end: () => DateTime(start.year, start.month, start.day + 7),
                ),
              );
            },
          ),
          if (_filter.hasDateRange)
            TextButton(
              onPressed: () => setState(
                () => _filter = _filter.copyWith(
                  start: () => null,
                  end: () => null,
                ),
              ),
              child: Text(l10n.anyDate),
            ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('filters.apply'),
            onPressed: () => Navigator.of(context).pop(_filter),
            child: Text(l10n.apply),
          ),
        ],
      ),
    );
  }
}
