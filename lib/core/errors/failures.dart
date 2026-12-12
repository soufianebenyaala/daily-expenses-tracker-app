/// Typed, user-safe failures thrown by repositories and use cases.
/// Presentation maps them to localized messages; raw library exceptions
/// never reach the UI (ADR 0001).
abstract class Failure implements Exception {
  const Failure(this.message);

  /// Developer-facing description. Contains no secrets or server internals.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// An operation needs a signed-in user and there is none.
class NotSignedInFailure extends Failure {
  const NotSignedInFailure() : super('No signed-in user.');
}

/// Input broke a business rule (amount <= 0, type mismatch, ...).
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// The record does not exist or is not visible to the current user.
class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// Local storage failed unexpectedly.
class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

/// Runs [action] and turns anything that is not a [Failure] into a
/// [StorageFailure], so raw exceptions never reach presentation (T31).
Future<T> guardFailures<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on Failure {
    rethrow;
  } on Object catch (e) {
    throw StorageFailure('Unexpected storage error: ${e.runtimeType}');
  }
}

/// Stream version of [guardFailures]. Takes a function so that errors
/// thrown while creating the stream (for example no signed-in user) become
/// stream errors too.
Stream<T> guardStream<T>(Stream<T> Function() create) {
  Failure toFailure(Object e) => e is Failure
      ? e
      : StorageFailure('Unexpected storage error: ${e.runtimeType}');
  final Stream<T> stream;
  try {
    stream = create();
  } on Object catch (e) {
    return Stream<T>.error(toFailure(e));
  }
  return stream.handleError((Object e) => throw toFailure(e));
}
