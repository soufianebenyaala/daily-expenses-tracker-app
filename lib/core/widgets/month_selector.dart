import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/core/utils/month.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Previous / current / next month control (T43).
class MonthSelector extends StatelessWidget {
  const MonthSelector({
    required this.month,
    required this.onChanged,
    super.key,
  });

  final Month month;
  final ValueChanged<Month> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = DateFormatter(
      Localizations.localeOf(context).toString(),
    ).monthYear(month.start);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          key: const Key('month.previous'),
          tooltip: l10n.previousMonth,
          // Mirrors automatically in right-to-left layouts.
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onChanged(month.previous),
        ),
        // Flexible so long month names or large text wrap instead of
        // overflowing on small phones (T63).
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 120),
            child: Text(
              label,
              key: const Key('month.label'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        IconButton(
          key: const Key('month.next'),
          tooltip: l10n.nextMonth,
          icon: const Icon(Icons.chevron_right),
          onPressed: () => onChanged(month.next),
        ),
      ],
    );
  }
}
