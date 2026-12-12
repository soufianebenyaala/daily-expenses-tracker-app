import 'dart:convert';

import 'package:daily_expenses_tracker/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

String _jwt(Map<String, Object> payload) {
  String enc(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${enc({'alg': 'HS256'})}.${enc(payload)}.signature';
}

void main() {
  AppConfig build({
    String env = 'development',
    String url = 'https://abc.supabase.co',
    String key = 'sb_publishable_abc123',
  }) => AppConfig.fromValues(
    environment: env,
    supabaseUrl: url,
    supabasePublishableKey: key,
  );

  test('accepts a valid configuration', () {
    final config = build();
    expect(config.environment, AppEnvironment.development);
    expect(config.supabaseUrl, 'https://abc.supabase.co');
  });

  test('accepts a legacy anon JWT key', () {
    expect(() => build(key: _jwt({'role': 'anon'})), returnsNormally);
  });

  test('reports every missing value', () {
    expect(
      () => build(env: '', url: '', key: ''),
      throwsA(
        isA<ConfigurationException>().having(
          (e) => e.problems.length,
          'problems',
          3,
        ),
      ),
    );
  });

  test('rejects new-style secret keys', () {
    expect(
      () => build(key: 'sb_secret_abc'),
      throwsA(isA<ConfigurationException>()),
    );
  });

  test('rejects legacy service_role JWT keys', () {
    expect(
      () => build(key: _jwt({'role': 'service_role'})),
      throwsA(isA<ConfigurationException>()),
    );
  });

  test('requires https except for local', () {
    expect(
      () => build(url: 'http://abc.supabase.co'),
      throwsA(isA<ConfigurationException>()),
    );
    expect(
      () => build(env: 'local', url: 'http://127.0.0.1:54321'),
      returnsNormally,
    );
  });

  test('toString never contains the key', () {
    expect(build().toString(), isNot(contains('sb_publishable_abc123')));
  });
}
