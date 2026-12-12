import 'dart:async';

import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/features/settings/domain/entities/user_preferences.dart';
import 'package:daily_expenses_tracker/features/settings/domain/usecases/preferences_usecases.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.preferences = const UserPreferences(),
    this.fromProfile = false,
    this.saveFailed = false,
  });

  final UserPreferences preferences;

  /// True once the signed-in user's profile is loaded. Until then (and
  /// when signed out) language and theme follow the device.
  final bool fromProfile;
  final bool saveFailed;

  SettingsState copyWith({
    UserPreferences? preferences,
    bool? fromProfile,
    bool saveFailed = false,
  }) => SettingsState(
    preferences: preferences ?? this.preferences,
    fromProfile: fromProfile ?? this.fromProfile,
    saveFailed: saveFailed,
  );

  @override
  List<Object?> get props => [preferences, fromProfile, saveFailed];
}

/// Currency, language, theme and first day of week (T60). Follows the
/// signed-in user and their profile row.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required this._watch,
    required this._save,
    required this._changeCurrency,
    required Stream<String?> userIds,
    String? initialUserId,
  }) : super(const SettingsState()) {
    _follow(initialUserId);
    _userSub = userIds.distinct().listen(_follow);
  }

  final WatchPreferences _watch;
  final SavePreferences _save;
  final ChangeCurrency _changeCurrency;
  late final StreamSubscription<String?> _userSub;
  StreamSubscription<UserPreferences?>? _prefsSub;
  String? _userId;

  void _follow(String? userId) {
    if (userId == _userId && _prefsSub != null) return;
    _userId = userId;
    unawaited(_prefsSub?.cancel());
    _prefsSub = null;
    if (userId == null) {
      emit(const SettingsState());
      return;
    }
    _prefsSub = _watch(userId).listen(
      (p) => emit(
        p == null
            ? const SettingsState()
            : state.copyWith(preferences: p, fromProfile: true),
      ),
      onError: (Object _) {},
    );
  }

  Future<void> _apply(UserPreferences next) async {
    final previous = state;
    emit(state.copyWith(preferences: next));
    try {
      await _save(next);
    } on Failure {
      emit(previous.copyWith(saveFailed: true));
    }
  }

  Future<void> setLanguage(AppLanguage l) =>
      _apply(state.preferences.copyWith(language: l));

  Future<void> setTheme(ThemePreference t) =>
      _apply(state.preferences.copyWith(theme: t));

  Future<void> setFirstDayOfWeek(int day) =>
      _apply(state.preferences.copyWith(firstDayOfWeek: day));

  /// What changing the currency would do, so the UI can explain it first.
  Future<CurrencyChangeEffect?> previewCurrencyChange() async {
    try {
      return await _changeCurrency.preview();
    } on Failure {
      return null;
    }
  }

  Future<void> setCurrency(Currency currency) async {
    try {
      await _changeCurrency(state.preferences, currency);
    } on Failure {
      emit(state.copyWith(saveFailed: true));
    }
  }

  @override
  Future<void> close() async {
    await _userSub.cancel();
    await _prefsSub?.cancel();
    return super.close();
  }
}
