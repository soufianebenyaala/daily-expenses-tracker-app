import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/widgets/category_visuals.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// One history row: category, title, time and a signed, coloured amount.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.transaction,
    required this.category,
    this.onTap,
    super.key,
  });

  final Transaction transaction;
  final Category? category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final colors = AppSemanticColors.of(context);
    final t = transaction;
    final income = t.type == TransactionType.income;
    final categoryName = category == null ? '' : categoryLabel(category!, l10n);
    final title = t.title.isNotEmpty ? t.title : categoryName;
    final time = DateFormatter(locale).time(t.occurredAt.toLocal());
    final amount = MoneyFormatter(locale).format(t.amount);
    final amountText = Text(
      // The sign and colour both carry the direction (not colour alone).
      '${income ? '+' : '−'}$amount',
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: income ? colors.income : colors.expense,
        fontWeight: FontWeight.w600,
      ),
    );
    final details = Text(
      t.title.isNotEmpty ? '$categoryName · $time' : time,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    // With very large text the amount moves under the title instead of
    // squeezing it out of the row (T63).
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;
    return ListTile(
      onTap: onTap,
      leading: CategoryAvatar(
        icon: category?.icon ?? 'circle',
        color: category?.color ?? '#808080',
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [details, amountText],
            )
          : details,
      trailing: largeText ? null : amountText,
    );
  }
}
