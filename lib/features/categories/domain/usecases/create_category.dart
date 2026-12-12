import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';

class CreateCategory {
  const CreateCategory(this._repository);

  final CategoryRepository _repository;

  Future<Category> call(CategoryDraft draft) {
    final errors = CategoryRules.validate(draft);
    if (errors.isNotEmpty) throw CategoryFailure(errors);
    return _repository.create(draft);
  }
}
