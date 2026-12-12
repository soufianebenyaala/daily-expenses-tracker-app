import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';

/// System categories plus the signed-in user's custom categories.
abstract interface class CategoryRepository {
  /// Active categories by default; system first, then by name.
  Stream<List<Category>> watchCategories({
    TransactionType? type,
    bool includeInactive = false,
  });

  /// Includes inactive categories, so history can still show their labels.
  Future<Category?> getById(String id);

  /// Creates a custom category for the signed-in user. Throws
  /// [CategoryFailure] with [CategoryError.duplicateName] when an active
  /// category of the same type already uses the name.
  Future<Category> create(CategoryDraft draft);

  /// Updates name, icon and colour of an own custom category. The type
  /// cannot change once created.
  Future<Category> update(String id, CategoryDraft draft);

  /// Deactivates or reactivates an own custom category. Categories are
  /// never deleted, so past transactions keep their labels.
  Future<Category> setActive(String id, {required bool active});
}
