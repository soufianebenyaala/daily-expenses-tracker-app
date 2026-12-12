import 'dart:convert';

/// Build environment the app was compiled for.
enum AppEnvironment { local, development, production }

/// Raised when required build-time configuration is missing or unsafe.
class ConfigurationException implements Exception {
  const ConfigurationException(this.problems);

  /// Human-readable problems, safe to show in the UI. Never contains secrets.
  final List<String> problems;

  @override
  String toString() => 'ConfigurationException: ${problems.join('; ')}';
}

/// Supabase connection settings, supplied at build time with
/// `--dart-define-from-file=env/<environment>.json`.
///
/// Only the project URL and the publishable (anon) key belong here. The
/// `service_role` / secret key must never be shipped in the app, so it is
/// rejected explicitly.
class AppConfig {
  const AppConfig._({
    required this.environment,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
  });

  /// Reads the compile-time values. Throws [ConfigurationException] when
  /// anything is missing or unsafe.
  factory AppConfig.fromEnvironment() => AppConfig.fromValues(
    environment: const String.fromEnvironment('APP_ENV'),
    supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
    supabasePublishableKey: const String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
    ),
  );

  /// Validates raw values. Exposed for tests.
  factory AppConfig.fromValues({
    required String environment,
    required String supabaseUrl,
    required String supabasePublishableKey,
  }) {
    final problems = <String>[];

    final env = _parseEnvironment(environment.trim());
    if (env == null) {
      problems.add(
        'APP_ENV must be one of: '
        '${AppEnvironment.values.map((e) => e.name).join(', ')}.',
      );
    }

    final url = supabaseUrl.trim();
    final uri = Uri.tryParse(url);
    if (url.isEmpty) {
      problems.add('SUPABASE_URL is missing.');
    } else if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      problems.add('SUPABASE_URL is not a valid URL.');
    } else if (uri.scheme != 'https' && env != AppEnvironment.local) {
      problems.add(
        'SUPABASE_URL must use https outside the local environment.',
      );
    }

    final key = supabasePublishableKey.trim();
    if (key.isEmpty) {
      problems.add('SUPABASE_PUBLISHABLE_KEY is missing.');
    } else if (looksLikeSecretKey(key)) {
      problems.add(
        'SUPABASE_PUBLISHABLE_KEY looks like a secret/service_role key. '
        'Use the publishable (anon) key only.',
      );
    }

    if (problems.isNotEmpty) throw ConfigurationException(problems);
    return AppConfig._(
      environment: env!,
      supabaseUrl: url,
      supabasePublishableKey: key,
    );
  }

  final AppEnvironment environment;
  final String supabaseUrl;
  final String supabasePublishableKey;

  bool get isProduction => environment == AppEnvironment.production;

  static AppEnvironment? _parseEnvironment(String value) {
    for (final e in AppEnvironment.values) {
      if (e.name == value) return e;
    }
    return null;
  }

  /// Detects Supabase secret keys: new-style `sb_secret_...` keys and legacy
  /// JWT keys whose payload has `"role":"service_role"`.
  static bool looksLikeSecretKey(String key) {
    if (key.startsWith('sb_secret_')) return true;
    final parts = key.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = String.fromCharCodes(
        _base64UrlDecode(parts[1]),
      ).replaceAll(' ', '');
      return payload.contains('"role":"service_role"');
    } on FormatException {
      return false;
    }
  }

  static List<int> _base64UrlDecode(String input) {
    var s = input.replaceAll('-', '+').replaceAll('_', '/');
    while (s.length % 4 != 0) {
      s += '=';
    }
    return base64.decode(s);
  }

  /// Never print the key.
  @override
  String toString() =>
      'AppConfig(environment: ${environment.name}, supabaseUrl: $supabaseUrl)';
}
