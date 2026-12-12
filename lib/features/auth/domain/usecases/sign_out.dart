import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/user_data_repository.dart';

/// Signs out and removes the user's cached records from the device.
///
/// Privacy policy (T24): local data belongs to one account and is cleared
/// on sign-out. Unsynced changes would be lost, so callers check
/// [UserDataRepository.pendingChangeCount] and ask the user first.
class SignOut {
  const SignOut(this._auth, this._userData);

  final AuthRepository _auth;
  final UserDataRepository _userData;

  Future<void> call() async {
    final userId = _auth.currentUser?.id;
    await _auth.signOut();
    if (userId != null) await _userData.clearLocalData(userId);
  }
}
