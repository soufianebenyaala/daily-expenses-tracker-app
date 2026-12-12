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
final class NotSignedInFailure extends Failure {
  const NotSignedInFailure() : super('No signed-in user.');
}

/// Input broke a business rule (amount <= 0, type mismatch, ...).
final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// The record does not exist or is not visible to the current user.
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// Local storage failed unexpectedly.
final class StorageFailure extends Failure {
  const StorageFailure(super.message);
}
