import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/entities/wallet.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/repositories/wallet_repository.dart';

class WatchWallets {
  const WatchWallets(this._repository);

  final WalletRepository _repository;

  Stream<List<Wallet>> call() => guardStream(_repository.watchWallets());
}
