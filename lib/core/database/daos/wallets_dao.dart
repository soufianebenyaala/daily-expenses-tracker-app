import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:drift/drift.dart';

part 'wallets_dao.g.dart';

/// Local data source for wallets (T19).
@DriftAccessor(tables: [Wallets])
class WalletsDao extends DatabaseAccessor<AppDatabase> with _$WalletsDaoMixin {
  WalletsDao(super.attachedDatabase);

  /// Default wallet first, then oldest first.
  Stream<List<WalletRow>> watchWallets(
    String userId, {
    bool includeArchived = false,
  }) {
    return (select(wallets)
          ..where((w) {
            var e = w.userId.equals(userId);
            if (!includeArchived) e = e & w.archivedAt.isNull();
            return e;
          })
          ..orderBy([
            (w) => OrderingTerm.desc(w.isDefault),
            (w) => OrderingTerm.asc(w.createdAt),
          ]))
        .watch();
  }

  Future<WalletRow?> getById(String userId, String id) => (select(
    wallets,
  )..where((w) => w.id.equals(id) & w.userId.equals(userId))).getSingleOrNull();

  Future<void> insertWallet(WalletsCompanion row) => into(wallets).insert(row);

  Future<int> updateWallet(
    String userId,
    String id,
    WalletsCompanion changes,
  ) => (update(
    wallets,
  )..where((w) => w.id.equals(id) & w.userId.equals(userId))).write(changes);
}
