import 'dart:async';

import 'package:daily_expenses_tracker/app/router/app_routes.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/widgets/app_card.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/widgets/auth_error_text.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/widgets/preferences_section.dart';
import 'package:daily_expenses_tracker/features/sync/presentation/widgets/sync_status.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Settings: sync status, preferences (T60), categories (T27) and the
/// account section with sign-out (T24).
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _confirmSignOut(BuildContext context, int pending) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<AuthBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signOutConfirmTitle),
        content: Text(l10n.signOutConfirmMessage(pending)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );
    bloc.add(
      confirmed ?? false
          ? const AuthSignOutRequested(confirmed: true)
          : const AuthSignOutCancelled(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (a, b) =>
          a.pendingChangesBeforeSignOut != b.pendingChangesBeforeSignOut ||
          a.signOutError != b.signOutError,
      listener: (context, state) {
        final pending = state.pendingChangesBeforeSignOut;
        if (pending != null) unawaited(_confirmSignOut(context, pending));
        if (state.signOutError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(authErrorMessage(l10n, state.signOutError!)),
            ),
          );
        }
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(l10n.tabSettings)),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            const AppCard(padding: EdgeInsets.zero, child: SyncSettingsTile()),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.preferencesSection,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            const PreferencesSection(),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                key: const Key('settings.categories'),
                leading: const Icon(Icons.category_outlined),
                title: Text(l10n.categories),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.goNamed(AppRouteNames.categories),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.accountSection,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  if (state.user?.email != null)
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(l10n.signedInAs(state.user!.email!)),
                    ),
                  ListTile(
                    key: const Key('settings.privacy'),
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(l10n.privacyTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.goNamed(AppRouteNames.privacy),
                  ),
                  ListTile(
                    key: const Key('settings.signOut'),
                    leading: const Icon(Icons.logout),
                    title: Text(l10n.signOut),
                    onTap: () => context.read<AuthBloc>().add(
                      const AuthSignOutRequested(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
