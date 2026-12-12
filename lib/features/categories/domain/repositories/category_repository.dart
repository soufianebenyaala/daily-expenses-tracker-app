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
}
