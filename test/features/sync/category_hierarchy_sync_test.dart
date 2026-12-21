import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/core/money/currency.dart';
import 'package:daily_expenses_tracker/core/money/money.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/category_rules.dart';
import 'package:daily_expenses_tracker/features/categories/domain/entities/category.dart';
import 'package:daily_expenses_tracker/features/sync/data/sync_engine.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_sync_remote.dart';
import '../../helpers/test_database.dart';

/// One phone with its own database, clock and server connection.
class Phone {
  Phone(this.server) : db = openTestDatabase(), user = SessionUser(userA) {
    remote = server.clientFor(userA);
  }

  final FakeServer server;
  final AppDatabase db;
  final SessionUser user;
  late final FakeSyncRemote remote;
  DateTime now = DateTime.utc(2026, 12, 12, 9);

  DateTime _clock() => now;

  /// Moves this phone's clock on, so later edits are newer.
  void tick([int seconds = 5]) => now = now.add(Duration(seconds: seconds));

  late final categories = LocalCategoryRepository(db, user, clock: _clock);
  late final transactions = LocalTransactionRepository(
    db,
    user,
    clock: _clock,
  );
  late final engine = SyncEngine(
    db,
    remote,
    user,
    clock: _clock,
    delay: (_) async {},
    pageSize: 2,
  );

  Future<SyncReport> sync() => engine.run();

  Future<Category> add(String name, {String? parentId}) async {
    tick();
    return categories.create(
      CategoryDraft(
        name: name,
        type: TransactionType.expense,
        icon: 'circle',
        color: '#90A4AE',
        parentId: parentId,
      ),
    );
  }

  Future<CategoryRow> row(String id) =>
      (db.select(db.categories)..where((c) => c.id.equals(id))).getSingle();
}

void main() {
  late FakeServer server;
  final phones = <Phone>[];

  setUp(() => server = FakeServer()..addWallet('wa', userA));
  tearDown(() async {
    for (final p in phones) {
      await p.db.close();
    }
    phones.clear();
  });

  Future<Phone> phone() async {
    final p = Phone(server);
    phones.add(p);
    await p.db.seedSystemCategories();
    return p;
  }

  test('nested categories created offline upload parents first', () async {
    final a = await phone();
    a.remote.offline = true;
    final fruit = await a.add('Fruit', parentId: foodId);
    final apple = await a.add('Apple', parentId: fruit.id);
    final granny = await a.add('Granny Smith', parentId: apple.id);
    // Renaming the parent last makes it the newest pending change: a plain
    // oldest-first upload would send the children before it.
    a.tick();
    await a.categories.update(
      fruit.id,
      const CategoryDraft(
        name: 'Fruits',
        type: TransactionType.expense,
        icon: 'circle',
        color: '#90A4AE',
        parentId: '1453d32b-bcc0-5c64-b44d-474ec117d6f8',
      ),
    );
    expect((await a.sync()).offline, isTrue);

    a.remote.offline = false;
    final report = await a.sync();
    expect(report.refused, 0);
    expect(report.uploaded, 3);
    expect(server.row('categories', fruit.id)!['parent_id'], foodId);
    expect(server.row('categories', apple.id)!['parent_id'], fruit.id);
    expect(server.row('categories', granny.id)!['parent_id'], apple.id);

    // Another device rebuilds the same hierarchy, even with small pages
    // where a child can arrive before its parent.
    final b = await phone();
    await b.sync();
    final onB = await b.categories.watchCategories().first;
    final byId = {for (final c in onB) c.id: c};
    expect(byId[granny.id]!.parentId, apple.id);
    expect(byId[apple.id]!.parentId, fruit.id);
    expect(byId[fruit.id]!.name, 'Fruits');
  });

  test('moved categories synchronize to other devices', () async {
    final a = await phone();
    final b = await phone();
    final fruit = await a.add('Fruit', parentId: foodId);
    final veg = await a.add('Vegetables', parentId: foodId);
    final tomato = await a.add('Tomato', parentId: fruit.id);
    await a.sync();
    await b.sync();
    expect((await b.row(tomato.id)).parentId, fruit.id);

    a.tick();
    await a.categories.move(
      MoveCategoryParams(categoryId: tomato.id, newParentId: veg.id),
    );
    await a.sync();
    await b.sync();
    expect(server.row('categories', tomato.id)!['parent_id'], veg.id);
    expect((await b.row(tomato.id)).parentId, veg.id);
  });

  test('a parent deleted on one device survives when another device '
      'added a subcategory offline', () async {
    final a = await phone();
    final b = await phone();
    final fruit = await a.add('Fruit', parentId: foodId);
    await a.sync();
    await b.sync();

    b.remote.offline = true;
    final banana = await b.add('Banana', parentId: fruit.id);

    a.tick(30);
    await a.categories.delete(fruit.id);
    await a.sync();
    expect(server.row('categories', fruit.id)!['deleted_at'], isNotNull);

    b.remote.offline = false;
    final report = await b.sync();
    expect(report.refused, 0, reason: 'parent restored before the child');
    expect(server.row('categories', fruit.id)!['deleted_at'], isNull);
    expect(server.row('categories', banana.id)!['parent_id'], fruit.id);
    expect((await b.row(fruit.id)).deletedAt, isNull);

    await a.sync();
    final onA = await a.categories.watchCategories().first;
    expect(onA.map((c) => c.id), containsAll([fruit.id, banana.id]));
  });

  test(
    'a transaction added offline keeps a category deleted elsewhere',
    () async {
      final a = await phone();
      final b = await phone();
      final pets = await a.add('Pets');
      await a.sync();
      await b.sync();

      b.remote.offline = true;
      b.tick();
      final t = await b.transactions.add(
        NewTransaction(
          walletId: 'wa',
          categoryId: pets.id,
          amount: const Money(9000, Currency.tnd),
          type: TransactionType.expense,
          occurredAt: b.now,
        ),
      );
      a.tick(30);
      await a.categories.delete(pets.id);
      await a.sync();

      b.remote.offline = false;
      final report = await b.sync();
      expect(report.refused, 0);
      expect(server.row('categories', pets.id)!['deleted_at'], isNull);
      expect(server.row('transactions', t.id)!['category_id'], pets.id);
    },
  );

  test('crossed moves on two devices never leave a cycle', () async {
    final a = await phone();
    final b = await phone();
    final x = await a.add('X');
    final y = await a.add('Y');
    await a.sync();
    await b.sync();

    b.remote.offline = true;
    b.tick(10);
    await b.categories.move(
      MoveCategoryParams(categoryId: y.id, newParentId: x.id),
    );

    a.tick(20);
    await a.categories.move(
      MoveCategoryParams(categoryId: x.id, newParentId: y.id),
    );
    await a.sync();

    b.remote.offline = false;
    final report = await b.sync();
    expect(report.refused, 0);
    // The server's move wins; B's crossing move gives way to the top level.
    expect(server.row('categories', x.id)!['parent_id'], y.id);
    expect(server.row('categories', y.id)!['parent_id'], isNull);
    expect((await b.row(x.id)).parentId, y.id);
    expect((await b.row(y.id)).parentId, isNull);

    await a.sync();
    expect((await a.row(y.id)).parentId, isNull);
  });

  test(
    'category tombstones upload after the transactions that used them',
    () async {
      final a = await phone();
      await a.sync(); // pulls the wallet
      final pets = await a.add('Pets');
      final t = await a.transactions.add(
        NewTransaction(
          walletId: 'wa',
          categoryId: pets.id,
          amount: const Money(1000, Currency.tnd),
          type: TransactionType.expense,
          occurredAt: a.now,
        ),
      );
      await a.sync();
      a.tick();
      await a.transactions.delete(t.id);
      a.tick();
      await a.categories.delete(pets.id);
      final report = await a.sync();
      expect(report.refused, 0);
      expect(server.row('transactions', t.id)!['deleted_at'], isNotNull);
      expect(server.row('categories', pets.id)!['deleted_at'], isNotNull);
    },
  );

  test(
    'concurrent edits of one category: last change wins per record',
    () async {
      final a = await phone();
      final b = await phone();
      final fruit = await a.add('Fruit', parentId: foodId);
      final veg = await a.add('Vegetables', parentId: foodId);
      await a.sync();
      await b.sync();

      a.tick(10);
      await a.categories.update(
        fruit.id,
        CategoryDraft(
          name: 'Fresh fruit',
          type: TransactionType.expense,
          icon: 'circle',
          color: '#90A4AE',
          parentId: foodId,
        ),
      );
      // B's move is the later change (clock ahead of the server's).
      b.now = DateTime.utc(2026, 12, 12, 11);
      await b.categories.move(
        MoveCategoryParams(categoryId: fruit.id, newParentId: veg.id),
      );
      await a.sync();
      await b.sync();
      await a.sync();
      for (final p in [a, b]) {
        final r = await p.row(fruit.id);
        expect(r.parentId, veg.id);
        expect(r.name, 'Fruit');
      }
    },
  );
}
