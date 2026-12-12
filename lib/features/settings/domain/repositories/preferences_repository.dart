import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';

/// Reads and writes the signed-in user's preferences (T60).
abstract interface class PreferencesRepository {
  /// Live preferences of [userId]; null until the profile is cached.
  Stream<UserPreferences?> watch(String userId);

  /// Saves locally (marked for sync) so the change survives a restart and
  /// reaches other devices on the next sync.
  Future<void> save(UserPreferences preferences);

  /// True when the default wallet already holds amounts (transactions,
  /// deleted ones included, or budgets), so its currency cannot change.
  Future<bool> defaultWalletHasEntries();

  /// Sets the default wallet's currency. Only allowed while it is empty.
  Future<void> setDefaultWalletCurrency(String code);
}
