import 'package:daily_expenses_tracker/core/widgets/coming_soon.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder until its feature task is implemented.
class BudgetsPage extends StatelessWidget {
  const BudgetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).tabBudgets)),
      body: const ComingSoon(icon: Icons.savings_outlined),
    );
  }
}
