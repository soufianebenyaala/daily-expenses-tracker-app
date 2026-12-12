import 'package:daily_expenses_tracker/core/widgets/coming_soon.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Add/edit transaction form. Placeholder until T33.
class TransactionFormPage extends StatelessWidget {
  const TransactionFormPage({this.transactionId, super.key});

  /// Null when creating a new transaction.
  final String? transactionId;

  bool get isEditing => transactionId != null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? l10n.editTransaction : l10n.addTransaction),
      ),
      body: const ComingSoon(icon: Icons.edit_note),
    );
  }
}
