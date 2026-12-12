import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Guards against accidental deletes (T38). Resolves to true to delete.
Future<bool> confirmDeleteTransaction(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.deleteTransactionTitle),
      content: Text(l10n.deleteTransactionMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('deleteTransaction.confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  return result ?? false;
}
