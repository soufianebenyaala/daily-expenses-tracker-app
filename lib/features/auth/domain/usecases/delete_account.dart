import 'package:daily_expenses_tracker/features/auth/domain/repositories/auth_repository.dart';
import 'package:daily_expenses_tracker/features/auth/domain/repositories/user_data_repository.dart';

/// Deletes the account on the server, then this device's cached copy
/// (T65). Policy in docs/PRIVACY.md: deletion is permanent and covers the
/// profile, wallets, categories, transactions and budgets.
class DeleteAccount {
  const DeleteAccount(this._auth, this._userData);

  final AuthRepository _auth;
  final UserDataRepository _userData;

  Future<void> call() async {
    final userId = _auth.currentUser?.id;
    await _auth.deleteAccount();
    if (userId != null) await _userData.clearLocalData(userId);
  }
}
