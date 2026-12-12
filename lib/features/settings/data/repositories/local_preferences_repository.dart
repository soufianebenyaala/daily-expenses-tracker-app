import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/domain/repositories/preferences_repository.dart';
import 'package:drift/drift.dart';

/// Drift-backed [PreferencesRepository] on the local `profiles` row.
class LocalPreferencesRepository implements PreferencesRepository {
  LocalPreferencesRepository(this._db, this._user, {this._clock = systemClock});

  final AppDatabase _db;
  final CurrentUser _user;
  final Clock _clock;

  String get _userId => _user.id ?? (throw const NotSignedInFailure());

  @override
  Stream<UserPreferences?> watch(String userId) =>
      (_db.select(_db.profiles)..where((p) => p.id.equals(userId)))
          .watchSingleOrNull()
          .map((row) => row == null ? null : toPreferences(row));

  @override
  Future<void> save(UserPreferences preferences) async {
    final userId = _userId;
    final now = _clock();
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.profiles,
      )..where((p) => p.id.equals(userId))).getSingleOrNull();
      final values = ProfilesCompanion(
        preferredCurrency: Value(preferences.currency.code),
        language: Value(preferences.language.name),
        theme: Value(preferences.theme.name),
        firstDayOfWeek: Value(preferences.firstDayOfWeek),
        updatedAt: Value(now),
        localUpdatedAt: Value(now),
        syncStatus: const Value(SyncStatus.pendingUpdate),
      );
      if (existing == null) {
        // Profile not downloaded yet (first sign-in offline). The server
        // row exists (sign-up trigger), so this is still an update.
        await _db
            .into(_db.profiles)
            .insert(
              values.copyWith(id: Value(userId), createdAt: Value(now)),
            );
      } else {
        await (_db.update(
          _db.profiles,
        )..where((p) => p.id.equals(userId))).write(values);
      }
    });
  }

  Future<WalletRow?> _defaultWallet(String userId) =>
      (_db.select(_db.wallets)
            ..where((w) => w.userId.equals(userId) & w.isDefault.equals(true)))
          .getSingleOrNull();

  @override
  Future<bool> defaultWalletHasEntries() async {
    final userId = _userId;
    final wallet = await _defaultWallet(userId);
    if (wallet == null) return false;
    final tx =
        await (_db.selectOnly(_db.transactions)
              ..addColumns([_db.transactions.id.count()])
              ..where(_db.transactions.walletId.equals(wallet.id)))
            .map((r) => r.read(_db.transactions.id.count()) ?? 0)
            .getSingle();
    final budgets =
        await (_db.selectOnly(_db.budgets)
              ..addColumns([_db.budgets.id.count()])
              ..where(_db.budgets.userId.equals(userId)))
            .map((r) => r.read(_db.budgets.id.count()) ?? 0)
            .getSingle();
    return tx + budgets > 0;
  }

  @override
  Future<void> setDefaultWalletCurrency(String code) async {
    final userId = _userId;
    await _db.transaction(() async {
      final wallet = await _defaultWallet(userId);
      if (wallet == null || wallet.currency == code) return;
      if (await defaultWalletHasEntries()) {
        throw StateError('Wallet already holds amounts');
      }
      final now = _clock();
      await (_db.update(
        _db.wallets,
      )..where((w) => w.id.equals(wallet.id))).write(
        WalletsCompanion(
          currency: Value(code),
          updatedAt: Value(now),
          localUpdatedAt: Value(now),
          syncStatus: Value(
            wallet.syncStatus == SyncStatus.pendingCreate
                ? SyncStatus.pendingCreate
                : SyncStatus.pendingUpdate,
          ),
        ),
      );
    });
  }

  static UserPreferences toPreferences(ProfileRow r) => UserPreferences(
    currency: Currency.of(r.preferredCurrency),
    language: AppLanguage.values.firstWhere(
      (l) => l.name == r.language,
      orElse: () => AppLanguage.en,
    ),
    theme: ThemePreference.values.firstWhere(
      (t) => t.name == r.theme,
      orElse: () => ThemePreference.system,
    ),
    firstDayOfWeek: r.firstDayOfWeek.clamp(1, 7),
  );
}
