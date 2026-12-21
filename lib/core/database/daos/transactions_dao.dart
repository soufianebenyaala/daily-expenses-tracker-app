import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:drift/drift.dart';

part 'transactions_dao.g.dart';

/// Totals of one transaction type within a period, in minor units.
typedef CategoryTotal = ({String categoryId, int totalMinor});

/// Local data source for transactions and dashboard aggregates (T19).
///
/// Every query is scoped to [userId] and ignores soft-deleted rows. Date
/// filters use explicit boundaries: `start` inclusive, `end` exclusive.
@DriftAccessor(tables: [Transactions])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.attachedDatabase);

  Expression<bool> _visible(String userId) =>
      transactions.userId.equals(userId) & transactions.deletedAt.isNull();

  Expression<bool> _period(DateTime? start, DateTime? end) {
    Expression<bool> e = const Constant(true);
    if (start != null) {
      e = e & transactions.occurredAt.isBiggerOrEqualValue(start);
    }
    if (end != null) e = e & transactions.occurredAt.isSmallerThanValue(end);
    return e;
  }

  /// Newest first. [search] matches title or notes, case-insensitively.
  /// [categoryId] matches the category and all of its subcategories.
  Stream<List<TransactionRow>> watchTransactions(
    String userId, {
    DateTime? start,
    DateTime? end,
    String? type,
    String? categoryId,
    String? search,
    int? limit,
  }) {
    final query = select(transactions)
      ..where((t) {
        var e = _visible(userId) & _period(start, end);
        if (type != null) e = e & t.type.equals(type);
        if (categoryId != null) e = e & _inCategorySubtree(categoryId);
        final term = search?.trim();
        if (term != null && term.isNotEmpty) {
          final pattern = '%${_escapeLike(term.toLowerCase())}%';
          e =
              e &
              (t.title.lower().like(pattern, escapeChar: r'\') |
                  t.notes.lower().like(pattern, escapeChar: r'\'));
        }
        return e;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    if (limit != null) query.limit(limit);
    return query.watch();
  }

  /// `category_id` is [categoryId] or one of its descendants, at any depth.
  /// A recursive CTE so a parent filter never double-counts or misses
  /// nested levels; watched queries also refresh when categories move.
  Expression<bool> _inCategorySubtree(String categoryId) {
    final quoted = "'${categoryId.replaceAll("'", "''")}'";
    return CustomExpression<bool>(
      'transactions.category_id IN ('
      'WITH RECURSIVE subtree(id) AS ('
      'SELECT $quoted '
      'UNION SELECT c.id FROM categories c '
      'JOIN subtree s ON c.parent_id = s.id'
      ') SELECT id FROM subtree)',
      watchedTables: [attachedDatabase.categories],
      precedence: Precedence.comparisonEq,
    );
  }

  Future<TransactionRow?> getById(String userId, String id) => (select(
    transactions,
  )..where((t) => t.id.equals(id) & _visible(userId))).getSingleOrNull();

  Future<void> insertTransaction(TransactionsCompanion row) =>
      into(transactions).insert(row);

  /// Returns the number of rows changed (0 when not found or deleted).
  Future<int> updateTransaction(
    String userId,
    String id,
    TransactionsCompanion changes,
  ) => (update(
    transactions,
  )..where((t) => t.id.equals(id) & _visible(userId))).write(changes);

  /// Marks a row deleted; the sync service propagates the tombstone.
  Future<int> softDelete(String userId, String id, DateTime now) =>
      updateTransaction(
        userId,
        id,
        TransactionsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          localUpdatedAt: Value(now),
          syncStatus: const Value(SyncStatus.pendingDelete),
        ),
      );

  /// Sum of income and expense amounts per type in one currency.
  Stream<Map<String, int>> watchTotalsByType(
    String userId, {
    required String currency,
    DateTime? start,
    DateTime? end,
  }) {
    final total = transactions.amountMinor.sum();
    final query = selectOnly(transactions)
      ..addColumns([transactions.type, total])
      ..where(
        _visible(userId) &
            _period(start, end) &
            transactions.currency.equals(currency),
      )
      ..groupBy([transactions.type]);
    return query.watch().map(
      (rows) => {
        for (final r in rows) r.read(transactions.type)!: r.read(total) ?? 0,
      },
    );
  }

  /// Totals per category for one type and currency, largest first.
  Stream<List<CategoryTotal>> watchTotalsByCategory(
    String userId, {
    required String type,
    required String currency,
    DateTime? start,
    DateTime? end,
  }) {
    final total = transactions.amountMinor.sum();
    final query = selectOnly(transactions)
      ..addColumns([transactions.categoryId, total])
      ..where(
        _visible(userId) &
            _period(start, end) &
            transactions.type.equals(type) &
            transactions.currency.equals(currency),
      )
      ..groupBy([transactions.categoryId])
      ..orderBy([OrderingTerm.desc(total)]);
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          (
            categoryId: r.read(transactions.categoryId)!,
            totalMinor: r.read(total) ?? 0,
          ),
      ],
    );
  }

  /// Income minus expenses for one wallet over its lifetime.
  Stream<int> watchWalletNet(String userId, String walletId) {
    final signed = CaseWhenExpression<int>(
      cases: [
        CaseWhen(
          transactions.type.equals('income'),
          then: transactions.amountMinor,
        ),
      ],
      orElse: -transactions.amountMinor,
    );
    final total = signed.sum();
    final query = selectOnly(transactions)
      ..addColumns([total])
      ..where(_visible(userId) & transactions.walletId.equals(walletId));
    return query.watchSingle().map((r) => r.read(total) ?? 0);
  }

  /// Rows waiting to be pushed to Supabase, including soft deletes.
  Future<List<TransactionRow>> pendingSync(String userId) =>
      (select(transactions)..where(
            (t) =>
                t.userId.equals(userId) &
                t.syncStatus.equalsValue(SyncStatus.synced).not(),
          ))
          .get();

  static String _escapeLike(String input) => input
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');
}
