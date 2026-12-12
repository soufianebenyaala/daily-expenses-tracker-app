import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:drift/drift.dart';

/// Drift-backed [CategoryRepository] (T20, T26-T29). Writes are local-first
/// and marked pending for sync; rules mirror the server's constraints.
class LocalCategoryRepository implements CategoryRepository {
  LocalCategoryRepository(
    this._db,
    this._user, {
    this._clock = systemClock,
    this._newId = uuidV4,
  });

  final AppDatabase _db;
  final CurrentUser _user;
  final Clock _clock;
  final IdGenerator _newId;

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

  @override
  Future<Category> create(CategoryDraft draft) async {
    final userId = _userId;
    final now = _clock();
    final id = _newId();
    await _db.transaction(() async {
      await _ensureUniqueName(userId, draft.name, draft.type);
      await _db.categoriesDao.insertCategory(
        CategoriesCompanion.insert(
          id: id,
          userId: Value(userId),
          name: CategoryRules.normalizeName(draft.name),
          type: draft.type.name,
          icon: Value(draft.icon),
          color: Value(draft.color.toUpperCase()),
          createdAt: now,
          updatedAt: now,
          localUpdatedAt: Value(now),
          syncStatus: const Value(SyncStatus.pendingCreate),
        ),
      );
    });
    return (await getById(id))!;
  }

  @override
  Future<Category> update(String id, CategoryDraft draft) async {
    final userId = _userId;
    final now = _clock();
    await _db.transaction(() async {
      final existing = await _ownCategory(userId, id);
      if (existing.type != draft.type.name) {
        throw CategoryFailure({CategoryError.typeChangeNotAllowed});
      }
      if (existing.isActive) {
        await _ensureUniqueName(userId, draft.name, draft.type, exceptId: id);
      }
      await _db.categoriesDao.updateOwnCategory(
        userId,
        id,
        CategoriesCompanion(
          name: Value(CategoryRules.normalizeName(draft.name)),
          icon: Value(draft.icon),
          color: Value(draft.color.toUpperCase()),
          updatedAt: Value(now),
          localUpdatedAt: Value(now),
          syncStatus: Value(_nextStatus(existing.syncStatus)),
        ),
      );
    });
    return (await getById(id))!;
  }

  @override
  Future<Category> setActive(String id, {required bool active}) async {
    final userId = _userId;
    final now = _clock();
    await _db.transaction(() async {
      final existing = await _ownCategory(userId, id);
      if (existing.isActive == active) return;
      if (active) {
        await _ensureUniqueName(
          userId,
          existing.name,
          TransactionType.fromName(existing.type),
          exceptId: id,
        );
      }
      await _db.categoriesDao.updateOwnCategory(
        userId,
        id,
        CategoriesCompanion(
          isActive: Value(active),
          updatedAt: Value(now),
          localUpdatedAt: Value(now),
          syncStatus: Value(_nextStatus(existing.syncStatus)),
        ),
      );
    });
    return (await getById(id))!;
  }

  /// Loads an own custom category; system categories are read-only.
  Future<CategoryRow> _ownCategory(String userId, String id) async {
    final row = await _db.categoriesDao.getById(userId, id);
    if (row == null) throw NotFoundFailure('Category $id not found.');
    if (row.userId == null) {
      throw CategoryFailure({CategoryError.systemCategoryReadOnly});
    }
    return row;
  }

  /// Duplicate naming policy: unique among active categories of the same
  /// type visible to the user (system + own), case-insensitive.
  Future<void> _ensureUniqueName(
    String userId,
    String name,
    TransactionType type, {
    String? exceptId,
  }) async {
    final key = CategoryRules.nameKey(name);
    final active = await _db.categoriesDao
        .watchCategories(userId, type: type.name)
        .first;
    final clash = active.any(
      (c) => c.id != exceptId && CategoryRules.nameKey(c.name) == key,
    );
    if (clash) throw CategoryFailure({CategoryError.duplicateName});
  }

  static SyncStatus _nextStatus(SyncStatus current) =>
      current == SyncStatus.pendingCreate
      ? SyncStatus.pendingCreate
      : SyncStatus.pendingUpdate;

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
