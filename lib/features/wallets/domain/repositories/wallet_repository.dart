import 'package:daily_expenses_tracker/features/wallets/domain/entities/wallet.dart';

/// Wallets of the signed-in user, oldest first.
abstract interface class WalletRepository {
  Stream<List<Wallet>> watchWallets({bool includeArchived = false});

  Future<Wallet?> getById(String id);
}
