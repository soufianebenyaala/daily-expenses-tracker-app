import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../schemas/schema.dart';

/// Upgrade-path tests (T18). Each committed schema snapshot in
/// `drift_schemas/` is opened and migrated to the current version, then the
/// result is compared with the expected schema.
///
/// With only version 1 so far, this verifies the v1 snapshot matches the
/// code. When version 2 is added, `knownVersions` grows automatically after
/// `dart run drift_dev make-migrations`, and every older version is migrated
/// and checked here, including data preservation tests added next to it.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  for (final from in GeneratedHelper.versions) {
    test('migrates from v$from to current', () async {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(connection);
      await verifier.migrateAndValidate(db, db.schemaVersion);
      await db.close();
    });
  }
}
