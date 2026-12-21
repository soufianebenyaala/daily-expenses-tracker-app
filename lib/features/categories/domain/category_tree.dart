import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:equatable/equatable.dart';

/// One category with its depth, in depth-first order (see
/// [CategoryTree.flatten]).
class CategoryTreeEntry extends Equatable {
  const CategoryTreeEntry({
    required this.category,
    required this.depth,
    required this.hasChildren,
  });

  final Category category;

  /// 0 for a root category.
  final int depth;
  final bool hasChildren;

  @override
  List<Object?> get props => [category, depth, hasChildren];
}

/// Read-only view of the category hierarchy, shared by every feature that
/// needs parents, children, paths or subtree totals (category management,
/// transaction pickers, filters, statistics and budgets).
///
/// Robust against incomplete or inconsistent data, which offline sync can
/// produce for a while:
/// - a category whose parent is not in the given list is treated as a root;
/// - a cycle (two devices moved categories under each other) is broken by
///   treating the first category of the loop, in input order, as a root.
///
/// Children keep the order of the input list (repositories return system
/// categories first, then by name).
class CategoryTree {
  CategoryTree(Iterable<Category> categories) {
    for (final c in categories) {
      _byId[c.id] = c;
    }
    for (final c in _byId.values) {
      final p = c.parentId;
      _parent[c.id] = p != null && _byId.containsKey(p) ? p : null;
    }
    _breakCycles();
    for (final c in _byId.values) {
      final p = _parent[c.id];
      if (p == null) {
        _roots.add(c);
      } else {
        (_children[p] ??= []).add(c);
      }
    }
  }

  final _byId = <String, Category>{};

  /// Effective parent links (missing parents and cycles removed).
  final _parent = <String, String?>{};
  final _children = <String, List<Category>>{};
  final _roots = <Category>[];

  void _breakCycles() {
    final done = <String>{};
    for (final start in _byId.keys) {
      final path = <String>[];
      final onPath = <String>{};
      String? id = start;
      while (id != null && !done.contains(id)) {
        if (!onPath.add(id)) {
          // `id` closes a loop: the loop starts at its first occurrence.
          final loop = path.sublist(path.indexOf(id));
          final first = _byId.keys.firstWhere(loop.contains);
          _parent[first] = null;
          break;
        }
        path.add(id);
        id = _parent[id];
      }
      done.addAll(path);
    }
  }

  Iterable<Category> get all => _byId.values;

  bool get isEmpty => _byId.isEmpty;

  Category? operator [](String id) => _byId[id];

  bool contains(String id) => _byId.containsKey(id);

  List<Category> get roots => List.unmodifiable(_roots);

  List<Category> rootsOf(TransactionType type) =>
      _roots.where((c) => c.type == type).toList();

  /// Direct children; roots when [id] is null.
  List<Category> childrenOf(String? id) =>
      id == null ? roots : List.unmodifiable(_children[id] ?? const []);

  bool hasChildren(String id) => _children[id]?.isNotEmpty ?? false;

  /// Effective parent (null for roots, orphans and broken cycles).
  Category? parentOf(String id) {
    final p = _parent[id];
    return p == null ? null : _byId[p];
  }

  /// Ancestors from the root down to the direct parent; empty for roots.
  List<Category> ancestorsOf(String id) {
    final result = <Category>[];
    var p = _parent[id];
    while (p != null) {
      result.insert(0, _byId[p]!);
      p = _parent[p];
    }
    return result;
  }

  /// Root-to-category path including the category itself; empty when the
  /// id is unknown.
  List<Category> pathOf(String id) {
    final c = _byId[id];
    return c == null ? const [] : [...ancestorsOf(id), c];
  }

  /// The top-level category of [id]'s branch.
  Category? rootOf(String id) {
    final path = pathOf(id);
    return path.isEmpty ? null : path.first;
  }

  int depthOf(String id) => ancestorsOf(id).length;

  /// Every category below [id], depth-first.
  List<Category> descendantsOf(String id) {
    final result = <Category>[];
    void visit(String parent) {
      for (final c in _children[parent] ?? const <Category>[]) {
        result.add(c);
        visit(c.id);
      }
    }

    visit(id);
    return result;
  }

  /// [id] plus every descendant id. Unknown ids yield just `{id}`, so a
  /// filter on a category that is not loaded still matches itself.
  Set<String> subtreeIdsOf(String id) => {
    id,
    for (final c in descendantsOf(id)) c.id,
  };

  /// True when [id] is [ancestorId] or lies below it.
  bool isInSubtree(String id, String ancestorId) {
    String? current = id;
    while (current != null) {
      if (current == ancestorId) return true;
      current = _parent[current];
    }
    return false;
  }

  /// Depth-first list of the whole forest (or one [type]), for indented
  /// lists. [include] filters entries; children of an excluded category
  /// are skipped too.
  List<CategoryTreeEntry> flatten({
    TransactionType? type,
    bool Function(Category category)? include,
  }) {
    final result = <CategoryTreeEntry>[];
    void visit(Category c, int depth) {
      if (include != null && !include(c)) return;
      result.add(
        CategoryTreeEntry(
          category: c,
          depth: depth,
          hasChildren: hasChildren(c.id),
        ),
      );
      for (final child in _children[c.id] ?? const <Category>[]) {
        visit(child, depth + 1);
      }
    }

    for (final r in _roots) {
      if (type == null || r.type == type) visit(r, 0);
    }
    return result;
  }

  /// Categories [moving] may be placed under: same type, not itself and not
  /// one of its own descendants (that would create a cycle). Depth-first.
  List<CategoryTreeEntry> validParentsFor(Category moving) => flatten(
    type: moving.type,
    include: (c) => c.id != moving.id,
  );

  /// Sums per category, including every descendant's amounts, from totals
  /// of transactions assigned directly to each category. Each transaction
  /// has exactly one category, so it is counted once per ancestor line and
  /// never twice within one total. Ids missing from the tree count as
  /// roots of their own.
  Map<String, int> subtreeTotals(Map<String, int> direct) {
    final totals = <String, int>{};
    for (final MapEntry(key: id, value: amount) in direct.entries) {
      if (amount == 0) continue;
      totals[id] = (totals[id] ?? 0) + amount;
      for (final a in ancestorsOf(id)) {
        totals[a.id] = (totals[a.id] ?? 0) + amount;
      }
    }
    return totals;
  }

  /// [direct] totals summed per top-level category.
  Map<String, int> rootTotals(Map<String, int> direct) {
    final totals = <String, int>{};
    for (final MapEntry(key: id, value: amount) in direct.entries) {
      final rootId = rootOf(id)?.id ?? id;
      totals[rootId] = (totals[rootId] ?? 0) + amount;
    }
    return totals;
  }
}
