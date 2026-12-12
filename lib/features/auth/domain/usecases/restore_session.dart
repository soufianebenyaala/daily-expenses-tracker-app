import 'package:daily_expenses_tracker/features/auth/domain/entities/auth_user.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';

/// Returns the user of the session persisted on the device, if any.
class RestoreSession {
  const RestoreSession(this._repository);

  final AuthRepository _repository;

  AuthUser? call() => _repository.currentUser;
}
