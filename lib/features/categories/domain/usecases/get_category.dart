import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';

/// Looks up any visible category, including inactive ones (for history).
class GetCategory {
  const GetCategory(this._repository);

  final CategoryRepository _repository;

  Future<Category?> call(String id) => _repository.getById(id);
}
