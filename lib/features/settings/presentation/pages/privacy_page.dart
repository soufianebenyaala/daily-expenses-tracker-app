import 'dart:async';

import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/widgets/app_card.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Explains where data lives and offers account deletion (T65).
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  Future<void> _confirmDelete(BuildContext context) async {
    final bloc = context.read<AuthBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (confirmed ?? false) bloc.add(const AuthDeleteAccountRequested());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget section(IconData icon, String title, String body) => AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(body),
              ],
            ),
          ),
        ],
      ),
    );

    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (a, b) =>
          b.deleteAccountError != null &&
          a.deleteAccountError != b.deleteAccountError,
      listener: (context, _) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.deleteAccountFailed))),
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(l10n.privacyTitle)),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            section(
              Icons.phone_android,
              l10n.privacyLocalTitle,
              l10n.privacyLocalBody,
            ),
            const SizedBox(height: AppSpacing.md),
            section(
              Icons.cloud_outlined,
              l10n.privacyCloudTitle,
              l10n.privacyCloudBody,
            ),
            const SizedBox(height: AppSpacing.md),
            section(
              Icons.logout,
              l10n.privacySignOutTitle,
              l10n.privacySignOutBody,
            ),
            const SizedBox(height: AppSpacing.md),
            section(
              Icons.delete_forever_outlined,
              l10n.privacyDeleteTitle,
              l10n.privacyDeleteBody,
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              key: const Key('privacy.delete'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                minimumSize: const Size.fromHeight(48),
              ),
              icon: state.deletingAccount
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_forever_outlined),
              label: Text(l10n.deleteAccount),
              onPressed: state.deletingAccount
                  ? null
                  : () => unawaited(_confirmDelete(context)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  bool _understood = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.deleteAccountConfirmTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.privacyDeleteBody),
            const SizedBox(height: AppSpacing.md),
            CheckboxListTile(
              key: const Key('delete.understand'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _understood,
              onChanged: (v) => setState(() => _understood = v ?? false),
              title: Text(l10n.deleteAccountConfirmCheck),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('delete.confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
            foregroundColor: theme.colorScheme.onError,
          ),
          onPressed: _understood ? () => Navigator.of(context).pop(true) : null,
          child: Text(l10n.deleteAccount),
        ),
      ],
    );
  }
}
