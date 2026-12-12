import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/entities/wallet.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/repositories/wallet_repository.dart';

/// Drift-backed [WalletRepository] (T20).
class LocalWalletRepository implements WalletRepository {
  LocalWalletRepository(this._db, this._user);

  final AppDatabase _db;
  final CurrentUser _user;

  String get _userId => _user.id ?? (throw const NotSignedInFailure());

  @override
  Stream<List<Wallet>> watchWallets({bool includeArchived = false}) => _db
      .walletsDao
      .watchWallets(_userId, includeArchived: includeArchived)
      .map((rows) => rows.map(toWallet).toList());

  @override
  Future<Wallet?> getById(String id) async {
    final row = await _db.walletsDao.getById(_userId, id);
    return row == null ? null : toWallet(row);
  }

  static Wallet toWallet(WalletRow r) {
    final currency = Currency.of(r.currency);
    return Wallet(
      id: r.id,
      name: r.name,
      currency: currency,
      openingBalance: Money(r.openingBalanceMinor, currency),
      isDefault: r.isDefault,
      archivedAt: r.archivedAt,
    );
  }
}
