import 'package:daily_expenses_tracker/features/sync/data/datasources/sync_remote_data_source.dart';
import 'package:daily_expenses_tracker/features/sync/domain/entities/sync_snapshot.dart';
import 'package:daily_expenses_tracker/features/sync/presentation/cubit/sync_cubit.dart';
import 'package:daily_expenses_tracker/features/sync/presentation/widgets/sync_status.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';

void main() {
  test('Postgres error codes map to sync error kinds', () {
    SyncErrorKind k(String? c) =>
        SupabaseSyncRemoteDataSource.classifyPostgrest(c);
    expect(k('23505'), SyncErrorKind.duplicate);
    expect(k('42501'), SyncErrorKind.forbidden);
    expect(k('23514'), SyncErrorKind.invalid);
    expect(k('503'), SyncErrorKind.network);
    expect(k('PGRST303'), SyncErrorKind.auth);
    expect(k(null), SyncErrorKind.unknown);
    expect(SyncErrorKind.network.isTransient, isTrue);
    expect(SyncErrorKind.invalid.isTransient, isFalse);
  });

  testWidgets('status never claims synced while changes are pending', (
    tester,
  ) async {
    final controller = FakeSyncController(
      const SyncSnapshot(outcome: SyncOutcome.success, pending: 2),
    );
    final cubit = SyncCubit(controller);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(body: SyncSettingsTile()),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('2 changes are waiting to sync.'), findsOneWidget);

    controller.push(const SyncSnapshot(outcome: SyncOutcome.success));
    await tester.pump();
    await tester.pump();
    expect(find.text('All changes are saved to your account.'), findsOneWidget);

    controller.push(
      const SyncSnapshot(outcome: SyncOutcome.failed, pending: 1, failed: 1),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text("1 change couldn't be synced."), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings.sync')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sync.now')));
    await tester.pump();
    expect(find.text('Try again'), findsOneWidget);
    expect(controller.syncCalls, 1);
    expect(controller.lastRetryFailed, isTrue);
    await tester.runAsync(cubit.close);
  });
}
