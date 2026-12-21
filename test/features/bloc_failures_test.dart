import 'package:daily_expenses_tracker/core/auth/current_user.dart';
import 'package:daily_expenses_tracker/core/database/app_database.dart';
import 'package:daily_expenses_tracker/features/budgets/data/repositories/local_budget_repository.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/usecases/budget_usecases.dart';
import 'package:daily_expenses_tracker/features/budgets/presentation/cubit/budgets_cubit.dart';
import 'package:daily_expenses_tracker/features/categories/data/repositories/local_category_repository.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/delete_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/move_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/set_category_active.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/cubit/categories_cubit.dart';
import 'package:daily_expenses_tracker/features/dashboard/data/repositories/local_dashboard_repository.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/usecases/dashboard_usecases.dart';
import 'package:daily_expenses_tracker/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/usecases/statistics_usecases.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/bloc/statistics_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/data/repositories/local_transaction_repository.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/delete_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/watch_transactions.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/bloc/transactions_bloc.dart';
import 'package:daily_expenses_tracker/features/wallets/data/repositories/local_wallet_repository.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_database.dart';

/// T67: when data cannot be loaded (here: no signed-in user, so every
/// repository refuses), each screen's bloc ends in its failure state
/// instead of loading forever or crashing.
void main() {
  late AppDatabase db;
  final signedOut = SessionUser();

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  Future<S> settle<S>(BlocBase<S> bloc, bool Function(S) done) async {
    if (done(bloc.state)) return bloc.state;
    return bloc.stream.firstWhere(done).timeout(const Duration(seconds: 5));
  }

  test('dashboard', () async {
    final transactions = LocalTransactionRepository(db, signedOut);
    final dashboard = LocalDashboardRepository(db, signedOut);
    final bloc = DashboardBloc(
      watchWallets: WatchWallets(LocalWalletRepository(db, signedOut)),
      watchCategories: WatchCategories(LocalCategoryRepository(db, signedOut)),
      watchBalance: WatchWalletBalance(dashboard),
      watchTotals: WatchMonthTotals(dashboard),
      watchSpending: WatchSpendingByCategory(dashboard),
      watchRecent: WatchRecentTransactions(transactions),
      watchBudget: WatchMonthBudget(LocalBudgetRepository(db, signedOut)),
    )..add(const DashboardStarted());
    final s = await settle(bloc, (s) => s.status == DashboardStatus.failure);
    expect(s.status, DashboardStatus.failure);
    await bloc.close();
  });

  test('transactions list', () async {
    final repo = LocalTransactionRepository(db, signedOut);
    final bloc = TransactionsBloc(
      watch: WatchTransactions(repo),
      watchCategories: WatchCategories(LocalCategoryRepository(db, signedOut)),
      delete: DeleteTransaction(repo),
    )..add(const TransactionsStarted());
    final s = await settle(bloc, (s) => s.status == TransactionsStatus.failure);
    expect(s.status, TransactionsStatus.failure);
    await bloc.close();
  });

  test('statistics', () async {
    final dashboard = LocalDashboardRepository(db, signedOut);
    final bloc = StatisticsBloc(
      watchWallets: WatchWallets(LocalWalletRepository(db, signedOut)),
      watchCategories: WatchCategories(LocalCategoryRepository(db, signedOut)),
      watchBreakdown: WatchCategoryBreakdown(dashboard),
      watchTrend: WatchTrend(LocalTransactionRepository(db, signedOut)),
      watchComparison: WatchMonthComparison(dashboard),
    )..add(const StatisticsStarted());
    final s = await settle(bloc, (s) => s.status == StatisticsStatus.failure);
    expect(s.status, StatisticsStatus.failure);
    await bloc.close();
  });

  test('budgets', () async {
    final budgets = LocalBudgetRepository(db, signedOut);
    final cubit = BudgetsCubit(
      watchWallets: WatchWallets(LocalWalletRepository(db, signedOut)),
      watchOverview: WatchBudgetOverview(
        budgets,
        LocalDashboardRepository(db, signedOut),
      ),
      save: SaveMonthlyBudget(budgets),
      delete: DeleteMonthlyBudget(budgets),
    );
    await cubit.start();
    final s = await settle(cubit, (s) => s.status == BudgetsStatus.failure);
    expect(s.status, BudgetsStatus.failure);
    await cubit.close();
  });

  test('categories', () async {
    final repo = LocalCategoryRepository(db, signedOut);
    final cubit = CategoriesCubit(
      WatchCategories(repo),
      SetCategoryActive(repo),
      move: MoveCategory(repo),
      impact: GetCategoryDeletionImpact(repo),
      delete: DeleteCategory(repo),
    );
    final s = await settle(cubit, (s) => s.status == CategoriesStatus.failure);
    expect(s.status, CategoriesStatus.failure);
    await cubit.close();
  });
}
