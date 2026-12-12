import 'package:uuid/uuid.dart';

/// Returns the current time. Injected so tests can control time.
typedef Clock = DateTime Function();

DateTime systemClock() => DateTime.now().toUtc();

/// Creates record ids. Client-generated UUIDs keep the same id locally and
/// on Supabase (spec 5.1 step 7).
typedef IdGenerator = String Function();

const _uuid = Uuid();
String uuidV4() => _uuid.v4();
