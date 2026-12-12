import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';

/// Deactivates (T29) or reactivates an own custom category.
class SetCategoryActive {
  const SetCategoryActive(this._repository);

  final CategoryRepository _repository;

  Future<Category> call(String id, {required bool active}) =>
      _repository.setActive(id, active: active);
}
