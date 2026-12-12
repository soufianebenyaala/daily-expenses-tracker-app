/// Currency metadata needed to convert between minor and major units.
///
/// Spec section 8: money is stored as integer minor units using the
/// currency's own precision. TND uses three decimals (millimes).
class Currency {
  const Currency(this.code, this.decimals);

  /// Looks up a currency by code. Unknown codes default to two decimals,
  /// which matches most ISO 4217 currencies.
  factory Currency.of(String code) {
    final upper = code.toUpperCase();
    return Currency(upper, _known[upper] ?? 2);
  }

  /// ISO 4217 code, for example `TND`.
  final String code;

  /// Number of minor-unit digits (TND = 3, EUR = 2, JPY = 0).
  final int decimals;

  static const tnd = Currency('TND', 3);

  static const _known = <String, int>{
    'TND': 3,
    'EUR': 2,
    'USD': 2,
    'GBP': 2,
    'MAD': 2,
    'DZD': 2,
    'LYD': 3,
    'KWD': 3,
    'BHD': 3,
    'OMR': 3,
    'JOD': 3,
    'JPY': 0,
  };

  @override
  bool operator ==(Object other) =>
      other is Currency && other.code == code && other.decimals == decimals;

  @override
  int get hashCode => Object.hash(code, decimals);

  @override
  String toString() => code;
}
