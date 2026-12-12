import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/domain/repositories/preferences_repository.dart';

class WatchPreferences {
  const WatchPreferences(this._repository);

  final PreferencesRepository _repository;

  Stream<UserPreferences?> call(String userId) =>
      guardStream(() => _repository.watch(userId));
}

class SavePreferences {
  const SavePreferences(this._repository);

  final PreferencesRepository _repository;

  Future<void> call(UserPreferences preferences) =>
      guardFailures(() => _repository.save(preferences));
}

/// What a currency change will do to existing data.
enum CurrencyChangeEffect {
  /// The wallet is empty: it switches to the new currency as well.
  walletFollows,

  /// The wallet already holds amounts: they keep their currency and are
  /// never converted. The new currency applies to new wallets.
  walletKeepsCurrency,
}

/// Changes the preferred currency without converting any stored amount
/// (T61).
class ChangeCurrency {
  const ChangeCurrency(this._repository);

  final PreferencesRepository _repository;

  Future<CurrencyChangeEffect> preview() => guardFailures(
    () async => await _repository.defaultWalletHasEntries()
        ? CurrencyChangeEffect.walletKeepsCurrency
        : CurrencyChangeEffect.walletFollows,
  );

  Future<CurrencyChangeEffect> call(
    UserPreferences current,
    Currency currency,
  ) => guardFailures(() async {
    final effect = await preview();
    if (effect == CurrencyChangeEffect.walletFollows) {
      await _repository.setDefaultWalletCurrency(currency.code);
    }
    await _repository.save(current.copyWith(currency: currency));
    return effect;
  });
}
