import 'dart:developer' as developer;

/// Minimal logger. Never pass secrets, tokens or personal data to it.
/// A crash-reporting service can be plugged in here later.
abstract final class AppLogger {
  static void error(String message, Object error, [StackTrace? stackTrace]) {
    developer.log(
      message,
      name: 'daily_expenses',
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void info(String message) {
    developer.log(message, name: 'daily_expenses', level: 800);
  }
}
