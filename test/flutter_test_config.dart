import 'dart:async';

import 'package:drift/drift.dart';

/// Global test setup. Tests open many short-lived in-memory databases on
/// purpose, so drift's multiple-instance warning is noise here.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  await testMain();
}
