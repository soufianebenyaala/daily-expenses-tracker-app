import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';

/// System categories plus the signed-in user's custom categories, organised
/// as a hierarchy through `Category.parentId`. Deleted categories are never
/// listed; [getById] still finds them so history keeps its labels.
abstract interface class CategoryRepository {
  /// Active categories by default; system first, then by name.
  Stream<List<Category>> watchCategories({
    TransactionType? type,
    bool includeInactive = false,
  });

  /// Includes inactive categories, so history can still show their labels.
  Future<Category?> getById(String id);

  /// Creates a custom category for the signed-in user, at the top level or
  /// under [CategoryDraft.parentId] (a system or own category of the same
  /// type). Throws [CategoryFailure] with [CategoryError.duplicateName]
  /// when an active sibling of the same type already uses the name, or a
  /// hierarchy error for an invalid parent.
  Future<Category> create(CategoryDraft draft);

  /// Updates name, icon, colour and parent of an own custom category. The
  /// type cannot change once created.
  Future<Category> update(String id, CategoryDraft draft);

  /// Moves an own custom category (with its whole subtree) under another
  /// parent, or to the top level. Refuses cycles and type mismatches.
  Future<Category> move(MoveCategoryParams params);

  /// What still depends on an own custom category.
  Future<CategoryDeletionImpact> deletionImpact(String id);

  /// Deletes an own custom category (tombstone, synced later). Throws
  /// [CategoryFailure] with the blocking reasons when subcategories,
  /// transactions or budgets still depend on it: nothing is ever deleted
  /// in cascade.
  Future<void> delete(String id);

  /// Deactivates or reactivates an own custom category. Categories are
  /// never deleted, so past transactions keep their labels.
  Future<Category> setActive(String id, {required bool active});
}
