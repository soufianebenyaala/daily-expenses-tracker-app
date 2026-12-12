import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';

/// Active categories for pickers, or all of them for management screens.
class WatchCategories {
  const WatchCategories(this._repository);

  final CategoryRepository _repository;

  Stream<List<Category>> call({
    TransactionType? type,
    bool includeInactive = false,
  }) => guardStream(
    () => _repository.watchCategories(
      type: type,
      includeInactive: includeInactive,
    ),
  );
}
