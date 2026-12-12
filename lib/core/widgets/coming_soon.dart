import 'package:daily_expenses_tracker/core/widgets/empty_state.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder body for screens whose feature task has not been built yet.
class ComingSoon extends StatelessWidget {
  const ComingSoon({this.icon = Icons.construction_outlined, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: icon,
      title: l10n.comingSoonTitle,
      message: l10n.comingSoonMessage,
    );
  }
}
