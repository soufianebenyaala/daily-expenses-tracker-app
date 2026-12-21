import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/entities/period_totals.dart';
import 'package:equatable/equatable.dart';

/// One slice of a hierarchical breakdown.
class CategoryShare extends Equatable {
  const CategoryShare({
    required this.categoryId,
    required this.amount,
    this.isDirect = false,
    this.canDrillDown = false,
  });

  final String categoryId;

  /// The category's own transactions plus all of its subcategories', or
  /// only its own when [isDirect].
  final Money amount;

  /// Transactions assigned to the opened parent itself rather than to one
  /// of its subcategories ("Food (no subcategory)").
  final bool isDirect;

  /// Some of [amount] comes from subcategories, so the slice can open.
  final bool canDrillDown;

  @override
  List<Object?> get props => [categoryId, amount, isDirect, canDrillDown];
}

/// Rolls per-category totals up the category hierarchy (statistics and
/// dashboard). Input totals come from transactions grouped by their own
/// category, so each transaction is counted exactly once per level: a
/// parent's slice is the sum of its own transactions and its descendants'.
abstract final class CategoryRollup {
  /// Slices for one level, largest first. At the top level ([parentId]
  /// null) one slice per root category. Below a parent: one slice per
  /// child with spending, plus a direct slice for the parent's own
  /// transactions. Slices of one level always add up to the level total.
  static List<CategoryShare> level(
    List<CategoryAmount> direct,
    CategoryTree tree, {
    String? parentId,
  }) {
    if (direct.isEmpty) return const [];
    final currency = direct.first.amount.currency;
    final directMap = <String, int>{
      for (final d in direct) d.categoryId: d.amount.minor,
    };
    final totals = tree.subtreeTotals(directMap);
    final shares = <CategoryShare>[];

    bool hasSpendingBelow(String id) =>
        tree.childrenOf(id).any((c) => (totals[c.id] ?? 0) > 0);

    if (parentId == null) {
      // Roots of the tree, plus ids the tree does not know (own roots).
      final ids = <String>{
        for (final id in directMap.keys) tree.rootOf(id)?.id ?? id,
      };
      for (final id in ids) {
        final total = totals[id] ?? 0;
        if (total == 0) continue;
        shares.add(
          CategoryShare(
            categoryId: id,
            amount: Money(total, currency),
            canDrillDown: hasSpendingBelow(id),
          ),
        );
      }
    } else {
      final own = directMap[parentId] ?? 0;
      if (own != 0) {
        shares.add(
          CategoryShare(
            categoryId: parentId,
            amount: Money(own, currency),
            isDirect: true,
          ),
        );
      }
      for (final c in tree.childrenOf(parentId)) {
        final total = totals[c.id] ?? 0;
        if (total == 0) continue;
        shares.add(
          CategoryShare(
            categoryId: c.id,
            amount: Money(total, currency),
            canDrillDown: hasSpendingBelow(c.id),
          ),
        );
      }
    }
    shares.sort((a, b) => b.amount.minor.compareTo(a.amount.minor));
    return shares;
  }

  /// Total spending of [categoryId] including all of its subcategories.
  static int subtreeTotal(
    List<CategoryAmount> direct,
    CategoryTree tree,
    String categoryId,
  ) {
    final ids = tree.subtreeIdsOf(categoryId);
    return direct
        .where((d) => ids.contains(d.categoryId))
        .fold(0, (sum, d) => sum + d.amount.minor);
  }
}
