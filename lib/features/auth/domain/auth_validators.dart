/// Client-side checks for auth forms. The server still validates.
abstract final class AuthValidators {
  static const minPasswordLength = 8;

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static bool isValidEmail(String value) => _email.hasMatch(value.trim());

  /// At least [minPasswordLength] characters with a letter and a digit.
  static bool isValidPassword(String value) =>
      value.length >= minPasswordLength &&
      RegExp('[A-Za-z]').hasMatch(value) &&
      RegExp(r'\d').hasMatch(value);
}
