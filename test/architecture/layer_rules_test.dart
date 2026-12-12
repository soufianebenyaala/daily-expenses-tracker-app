import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Enforces ADR 0001 import rules by scanning source files.
void main() {
  Iterable<File> dartFiles(String dir) => Directory(dir)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'));

  List<String> violations(Iterable<File> files, List<RegExp> forbidden) => [
    for (final f in files)
      for (final line in f.readAsLinesSync())
        if (line.startsWith('import ') && forbidden.any(line.contains))
          '${f.path}: $line',
  ];

  test('domain layers import no Flutter, Supabase or Drift', () {
    final domain = Directory('lib/features')
        .listSync()
        .whereType<Directory>()
        .map((d) => Directory('${d.path}/domain'))
        .where((d) => d.existsSync())
        .expand((d) => dartFiles(d.path));
    expect(
      violations(domain, [
        RegExp('package:flutter/'),
        RegExp('package:material_ui/'),
        RegExp('package:supabase'),
        RegExp('package:drift'),
        RegExp('/data/'),
        RegExp('/presentation/'),
      ]),
      isEmpty,
    );
  });

  test('only data layers, core/network and core/di import Supabase', () {
    final files = dartFiles('lib').where(
      (f) =>
          !f.path.contains('/data/') &&
          !f.path.contains('core/network/') &&
          !f.path.contains('core/di/'),
    );
    expect(violations(files, [RegExp('package:supabase')]), isEmpty);
  });

  test('presentation never imports data layers or the database', () {
    final files = dartFiles('lib').where(
      (f) => f.path.contains('/presentation/'),
    );
    expect(
      violations(files, [RegExp('/data/'), RegExp('core/database')]),
      isEmpty,
    );
  });
}
