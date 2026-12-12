import 'package:daily_expenses_tracker/app/theme/app_colors.dart';
import 'package:daily_expenses_tracker/app/theme/app_tokens.dart';
import 'package:daily_expenses_tracker/core/utils/formatters.dart';
import 'package:daily_expenses_tracker/features/sync/domain/entities/sync_snapshot.dart';
import 'package:daily_expenses_tracker/features/sync/presentation/cubit/sync_cubit.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// One sentence describing the sync state. Never says "synced" unless
/// nothing is pending and the last run succeeded.
String syncStatusText(BuildContext context, SyncSnapshot s) {
  final l10n = AppLocalizations.of(context);
  if (s.running) return l10n.syncSyncing;
  if (s.failed > 0) return l10n.syncFailed(s.failed);
  if (s.outcome == SyncOutcome.offline) {
    return s.pending > 0
        ? '${l10n.syncPending(s.pending)} ${l10n.syncOffline}'
        : l10n.syncOffline;
  }
  if (s.pending > 0) return l10n.syncPending(s.pending);
  if (s.isFullySynced) return l10n.syncAllSynced;
  if (s.outcome == SyncOutcome.failed) return l10n.syncFailedHint;
  return l10n.syncNotYet;
}

IconData syncStatusIcon(SyncSnapshot s) {
  if (s.running) return Icons.sync;
  if (s.failed > 0 || s.outcome == SyncOutcome.failed) {
    return Icons.sync_problem;
  }
  if (s.outcome == SyncOutcome.offline) return Icons.cloud_off_outlined;
  if (s.pending > 0) return Icons.cloud_upload_outlined;
  if (s.isFullySynced) return Icons.cloud_done_outlined;
  return Icons.cloud_queue;
}

/// Small app-bar button showing the sync state; opens details (T58).
class SyncStatusButton extends StatelessWidget {
  const SyncStatusButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncCubit, SyncSnapshot>(
      builder: (context, s) {
        final problem = s.failed > 0 || s.outcome == SyncOutcome.failed;
        return IconButton(
          key: const Key('sync.status'),
          tooltip: syncStatusText(context, s),
          icon: s.running
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Badge(
                  isLabelVisible: s.pending > 0,
                  label: Text('${s.pending}'),
                  child: Icon(
                    syncStatusIcon(s),
                    color: problem
                        ? AppSemanticColors.of(context).expense
                        : null,
                  ),
                ),
          onPressed: () => showSyncDetails(context),
        );
      },
    );
  }
}

Future<void> showSyncDetails(BuildContext context) {
  final cubit = context.read<SyncCubit>();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const SyncDetails()),
  );
}

/// Status sentence, last sync time and a sync/retry button.
class SyncDetails extends StatelessWidget {
  const SyncDetails({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return BlocBuilder<SyncCubit, SyncSnapshot>(
      builder: (context, s) {
        final last = s.lastSyncedAt;
        final dates = DateFormatter(locale);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(syncStatusIcon(s)),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    l10n.syncTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                child: Text(
                  syncStatusText(context, s),
                  key: const Key('sync.text'),
                ),
              ),
              if (last != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.syncLastSynced(
                    '${dates.mediumDate(last.toLocal())} '
                    '${dates.time(last.toLocal())}',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                key: const Key('sync.now'),
                icon: const Icon(Icons.sync),
                label: Text(s.failed > 0 ? l10n.syncRetry : l10n.syncNow),
                onPressed: s.running
                    ? null
                    : () => context.read<SyncCubit>().syncNow(),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Settings row with the sync state (T58).
class SyncSettingsTile extends StatelessWidget {
  const SyncSettingsTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<SyncCubit, SyncSnapshot>(
      builder: (context, s) => ListTile(
        key: const Key('settings.sync'),
        leading: Icon(syncStatusIcon(s)),
        title: Text(l10n.syncTitle),
        subtitle: Text(syncStatusText(context, s)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showSyncDetails(context),
      ),
    );
  }
}
