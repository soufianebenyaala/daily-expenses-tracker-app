import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';

/// Moves an own category, with its subcategories, under another parent or
/// to the top level.
class MoveCategory {
  const MoveCategory(this._repository);

  final CategoryRepository _repository;

  Future<Category> call(MoveCategoryParams params) async {
    if (params.newParentId == params.categoryId) {
      throw CategoryFailure({CategoryError.circularParent});
    }
    return _repository.move(params);
  }
}
