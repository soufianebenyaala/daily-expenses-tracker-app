import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';

/// What blocks deleting a category, so the UI can explain it first.
class GetCategoryDeletionImpact {
  const GetCategoryDeletionImpact(this._repository);

  final CategoryRepository _repository;

  Future<CategoryDeletionImpact> call(String id) =>
      _repository.deletionImpact(id);
}

/// Deletes an own category that nothing depends on. Never deletes
/// subcategories, transactions or budgets.
class DeleteCategory {
  const DeleteCategory(this._repository);

  final CategoryRepository _repository;

  Future<void> call(String id) => _repository.delete(id);
}
