import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';

/// Drift-backed [CategoryRepository] (T20). Create/edit/deactivate arrive
/// with the categories phase (T28-T29).
class LocalCategoryRepository implements CategoryRepository {
  LocalCategoryRepository(this._db, this._user);

  final AppDatabase _db;
  final CurrentUser _user;

  String get _userId => _user.id ?? (throw const NotSignedInFailure());

  @override
  Stream<List<Category>> watchCategories({
    TransactionType? type,
    bool includeInactive = false,
  }) => _db.categoriesDao
      .watchCategories(
        _userId,
        type: type?.name,
        includeInactive: includeInactive,
      )
      .map((rows) => rows.map(_toEntity).toList());

  @override
  Future<Category?> getById(String id) async {
    final row = await _db.categoriesDao.getById(_userId, id);
    return row == null ? null : _toEntity(row);
  }

  static Category _toEntity(CategoryRow r) => Category(
    id: r.id,
    name: r.name,
    type: TransactionType.fromName(r.type),
    icon: r.icon,
    color: r.color,
    isSystem: r.userId == null,
    isActive: r.isActive,
  );
}
