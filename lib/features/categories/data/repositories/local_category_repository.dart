import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/errors/failures.dart';
import 'package:daily_expenses_tracker/core/utils/clock.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_tree.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/repositories/category_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:drift/drift.dart';

/// Drift-backed [CategoryRepository] (T20, T26-T29, hierarchy). Writes are local-first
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
      await _ensureValidParent(userId, draft.type, draft.parentId);
      await _ensureUniqueName(userId, draft.name, draft.type, draft.parentId);
      await _db.categoriesDao.insertCategory(
        CategoriesCompanion.insert(
          id: id,
          userId: Value(userId),
          parentId: Value(draft.parentId),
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
      await _ensureValidParent(
        userId,
        draft.type,
        draft.parentId,
        categoryId: id,
      );
      if (existing.isActive) {
        await _ensureUniqueName(
          userId,
          draft.name,
          draft.type,
          draft.parentId,
          exceptId: id,
        );
      }
      await _db.categoriesDao.updateOwnCategory(
        userId,
        id,
        CategoriesCompanion(
          parentId: Value(draft.parentId),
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
          existing.parentId,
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

  @override
  Future<Category> move(MoveCategoryParams params) async {
    final userId = _userId;
    final now = _clock();
    final id = params.categoryId;
    await _db.transaction(() async {
      final existing = await _ownCategory(userId, id);
      if (existing.parentId == params.newParentId) return;
      final type = TransactionType.fromName(existing.type);
      await _ensureValidParent(
        userId,
        type,
        params.newParentId,
        categoryId: id,
      );
      if (existing.isActive) {
        await _ensureUniqueName(
          userId,
          existing.name,
          type,
          params.newParentId,
          exceptId: id,
        );
      }
      await _db.categoriesDao.updateOwnCategory(
        userId,
        id,
        CategoriesCompanion(
          parentId: Value(params.newParentId),
          updatedAt: Value(now),
          localUpdatedAt: Value(now),
          syncStatus: Value(_nextStatus(existing.syncStatus)),
        ),
      );
    });
    return (await getById(id))!;
  }

  @override
  Future<CategoryDeletionImpact> deletionImpact(String id) async {
    final userId = _userId;
    await _ownCategory(userId, id);
    return _impact(userId, id);
  }

  Future<CategoryDeletionImpact> _impact(String userId, String id) async {
    final dao = _db.categoriesDao;
    return CategoryDeletionImpact(
      subcategories: await dao.countLiveChildren(userId, id),
      transactions: await dao.countLiveTransactions(userId, id),
      budgets: await dao.countLiveBudgets(userId, id),
    );
  }

  @override
  Future<void> delete(String id) async {
    final userId = _userId;
    final now = _clock();
    await _db.transaction(() async {
      await _ownCategory(userId, id);
      final impact = await _impact(userId, id);
      if (!impact.canDelete) throw CategoryFailure(impact.blockers);
      // Always a tombstone, even for never-synced rows: soft-deleted
      // transactions may still reference the id locally (foreign key).
      await _db.categoriesDao.updateOwnCategory(
        userId,
        id,
        CategoriesCompanion(
          isActive: const Value(false),
          deletedAt: Value(now),
          updatedAt: Value(now),
          localUpdatedAt: Value(now),
          syncStatus: const Value(SyncStatus.pendingDelete),
        ),
      );
    });
  }

  /// Mirrors the server hierarchy trigger: the parent must be a live
  /// category visible to the user (system or own), of the same type, and
  /// neither the category itself nor one of its descendants.
  Future<void> _ensureValidParent(
    String userId,
    TransactionType type,
    String? parentId, {
    String? categoryId,
  }) async {
    if (parentId == null) return;
    final rows = await _db.categoriesDao.liveCategories(userId);
    final errors = CategoryRules.validateParent(
      tree: CategoryTree(rows.map(_toEntity)),
      type: type,
      parentId: parentId,
      categoryId: categoryId,
    );
    if (errors.isNotEmpty) throw CategoryFailure(errors);
  }

  /// Loads an own custom category; system categories are read-only.
  /// Deleted categories cannot change any more.
  Future<CategoryRow> _ownCategory(String userId, String id) async {
    final row = await _db.categoriesDao.getById(userId, id);
    if (row == null || row.deletedAt != null) {
      throw NotFoundFailure('Category $id not found.');
    }
    if (row.userId == null) {
      throw CategoryFailure({CategoryError.systemCategoryReadOnly});
    }
    return row;
  }

  /// Duplicate naming policy: unique among active siblings (same type and
  /// parent) visible to the user (system + own), case-insensitive. Matches
  /// the server's `categories_unique_active_sibling_name` index.
  Future<void> _ensureUniqueName(
    String userId,
    String name,
    TransactionType type,
    String? parentId, {
    String? exceptId,
  }) async {
    final key = CategoryRules.nameKey(name);
    final active = await _db.categoriesDao
        .watchCategories(userId, type: type.name)
        .first;
    final clash = active.any(
      (c) =>
          c.id != exceptId &&
          c.parentId == parentId &&
          CategoryRules.nameKey(c.name) == key,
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
    parentId: r.parentId,
  );
}
