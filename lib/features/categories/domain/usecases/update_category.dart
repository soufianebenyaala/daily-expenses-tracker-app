import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';

class UpdateCategory {
  const UpdateCategory(this._repository);

  final CategoryRepository _repository;

  Future<Category> call(String id, CategoryDraft draft) {
    final errors = CategoryRules.validate(draft);
    if (errors.isNotEmpty) throw CategoryFailure(errors);
    return _repository.update(id, draft);
  }
}
