import 'dart:async';

import 'package:daily_expenses_tracker/app/router/app_routes.dart';
import 'package:daily_expenses_tracker/app/router/auth_redirect.dart';
import 'package:daily_expenses_tracker/app/shell/app_shell.dart';
import 'package:daily_expenses_tracker/core/auth/auth_status.dart';
import 'package:daily_expenses_tracker/core/di/injection.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/reset_password.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_in.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/sign_up.dart';
import 'package:daily_expenses_tracker/features/auth/domain/usecases/update_password.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/cubit/auth_form_cubits.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/reset_password_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/sign_in_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/sign_up_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/splash_page.dart';
import 'package:daily_expenses_tracker/features/auth/presentation/pages/update_password_page.dart';
import 'package:daily_expenses_tracker/features/budgets/domain/usecases/budget_usecases.dart';
import 'package:daily_expenses_tracker/features/budgets/presentation/cubit/budgets_cubit.dart';
import 'package:daily_expenses_tracker/features/budgets/presentation/pages/budgets_page.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/create_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/delete_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/get_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/move_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/set_category_active.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/update_category.dart';
import 'package:daily_expenses_tracker/features/categories/domain/usecases/watch_categories.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/cubit/categories_cubit.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/cubit/category_form_cubit.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/pages/categories_page.dart';
import 'package:daily_expenses_tracker/features/categories/presentation/pages/category_form_page.dart';
import 'package:daily_expenses_tracker/features/dashboard/domain/usecases/dashboard_usecases.dart';
import 'package:daily_expenses_tracker/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:daily_expenses_tracker/features/dashboard/presentation/pages/home_page.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/pages/privacy_page.dart';
import 'package:daily_expenses_tracker/features/settings/presentation/pages/settings_page.dart';
import 'package:daily_expenses_tracker/features/statistics/domain/usecases/statistics_usecases.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/bloc/statistics_bloc.dart';
import 'package:daily_expenses_tracker/features/statistics/presentation/pages/statistics_page.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/entities/transaction_type.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/add_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/delete_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/get_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/update_transaction.dart';
import 'package:daily_expenses_tracker/features/transactions/domain/usecases/watch_transactions.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/bloc/transaction_form_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/bloc/transactions_bloc.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/pages/transaction_form_page.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/pages/transactions_page.dart';
import 'package:daily_expenses_tracker/features/wallets/domain/usecases/watch_wallets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the app router. Refreshes redirects whenever [authStatus] changes.
GoRouter createAppRouter({
  required AuthStatusNotifier authStatus,
  String initialLocation = AppRoutes.home,
}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    refreshListenable: authStatus,
    redirect: (context, state) => authRedirect(
      status: authStatus.value,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(
        path: '/',
        redirect: (_, _) => AppRoutes.home,
      ),
      GoRoute(
        path: AppRoutes.splash,
        name: AppRouteNames.splash,
        builder: (_, _) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        name: AppRouteNames.signIn,
        builder: (_, _) => BlocProvider(
          create: (_) => SignInCubit(SignIn(getIt())),
          child: const SignInPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        name: AppRouteNames.signUp,
        builder: (_, _) => BlocProvider(
          create: (_) => SignUpCubit(SignUp(getIt())),
          child: const SignUpPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        name: AppRouteNames.resetPassword,
        builder: (_, _) => BlocProvider(
          create: (_) => ResetPasswordCubit(ResetPassword(getIt())),
          child: const ResetPasswordPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.updatePassword,
        name: AppRouteNames.updatePassword,
        builder: (_, _) => BlocProvider(
          create: (_) => UpdatePasswordCubit(UpdatePassword(getIt())),
          child: const UpdatePasswordPage(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: AppRouteNames.home,
                builder: (context, _) => BlocProvider(
                  create: (_) => DashboardBloc(
                    watchWallets: WatchWallets(getIt()),
                    watchCategories: WatchCategories(getIt()),
                    watchBalance: WatchWalletBalance(getIt()),
                    watchTotals: WatchMonthTotals(getIt()),
                    watchSpending: WatchSpendingByCategory(getIt()),
                    watchRecent: WatchRecentTransactions(getIt()),
                    watchBudget: WatchMonthBudget(getIt()),
                  )..add(const DashboardStarted()),
                  child: HomePage(
                    onSeeAll: () => context.goNamed(AppRouteNames.transactions),
                    onOpenBudgets: () => context.goNamed(AppRouteNames.budgets),
                    onOpenTransaction: (t) async {
                      final result = await context
                          .pushNamed<TransactionFormResult>(
                            AppRouteNames.editTransaction,
                            pathParameters: {'id': t.id},
                          );
                      if (result != null && context.mounted) {
                        showTransactionResult(context, result);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transactions,
                name: AppRouteNames.transactions,
                builder: (context, _) => BlocProvider(
                  create: (_) => TransactionsBloc(
                    watch: WatchTransactions(getIt()),
                    watchCategories: WatchCategories(getIt()),
                    delete: DeleteTransaction(getIt()),
                  )..add(const TransactionsStarted()),
                  child: TransactionsPage(
                    onOpen: (t) async {
                      final result = await context
                          .pushNamed<TransactionFormResult>(
                            AppRouteNames.editTransaction,
                            pathParameters: {'id': t.id},
                          );
                      if (result != null && context.mounted) {
                        showTransactionResult(context, result);
                      }
                    },
                  ),
                ),
                routes: [
                  // Full-screen forms above the tab bar.
                  GoRoute(
                    path: AppRoutes.newTransaction,
                    name: AppRouteNames.newTransaction,
                    parentNavigatorKey: rootKey,
                    builder: (context, _) => _transactionForm(context, null),
                  ),
                  GoRoute(
                    path: AppRoutes.editTransaction,
                    name: AppRouteNames.editTransaction,
                    parentNavigatorKey: rootKey,
                    builder: (context, state) =>
                        _transactionForm(context, state.pathParameters['id']),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.statistics,
                name: AppRouteNames.statistics,
                builder: (_, _) => BlocProvider(
                  create: (_) => StatisticsBloc(
                    watchWallets: WatchWallets(getIt()),
                    watchCategories: WatchCategories(getIt()),
                    watchBreakdown: WatchCategoryBreakdown(getIt()),
                    watchTrend: WatchTrend(getIt()),
                    watchComparison: WatchMonthComparison(getIt()),
                  )..add(const StatisticsStarted()),
                  child: const StatisticsPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.budgets,
                name: AppRouteNames.budgets,
                builder: (_, _) => BlocProvider(
                  create: (_) {
                    final cubit = BudgetsCubit(
                      watchWallets: WatchWallets(getIt()),
                      watchOverview: WatchBudgetOverview(getIt(), getIt()),
                      save: SaveMonthlyBudget(getIt()),
                      delete: DeleteMonthlyBudget(getIt()),
                      watchCategoryBudgets: WatchCategoryBudgets(
                        getIt(),
                        getIt(),
                        getIt(),
                      ),
                      saveCategoryBudget: SaveCategoryBudget(getIt()),
                      deleteCategoryBudget: DeleteCategoryBudget(getIt()),
                      watchCategories: WatchCategories(getIt()),
                    );
                    unawaited(cubit.start());
                    return cubit;
                  },
                  child: const BudgetsPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                name: AppRouteNames.settings,
                builder: (_, _) => const SettingsPage(),
                routes: [
                  GoRoute(
                    path: AppRoutes.privacy,
                    name: AppRouteNames.privacy,
                    builder: (context, _) => const PrivacyPage(),
                  ),
                  GoRoute(
                    path: AppRoutes.categories,
                    name: AppRouteNames.categories,
                    builder: (context, _) => BlocProvider(
                      create: (_) => CategoriesCubit(
                        WatchCategories(getIt()),
                        SetCategoryActive(getIt()),
                        move: MoveCategory(getIt()),
                        impact: GetCategoryDeletionImpact(getIt()),
                        delete: DeleteCategory(getIt()),
                      ),
                      child: CategoriesPage(
                        onCreate: (type) => context.pushNamed(
                          AppRouteNames.newCategory,
                          queryParameters: {'type': type.name},
                        ),
                        onAddSubcategory: (parent) => context.pushNamed(
                          AppRouteNames.newCategory,
                          queryParameters: {
                            'type': parent.type.name,
                            'parent': parent.id,
                          },
                        ),
                        onEdit: (c) => context.pushNamed(
                          AppRouteNames.editCategory,
                          pathParameters: {'id': c.id},
                        ),
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: AppRoutes.newCategory,
                        name: AppRouteNames.newCategory,
                        parentNavigatorKey: rootKey,
                        builder: (context, state) => BlocProvider(
                          create: (_) => CategoryFormCubit(
                            create: CreateCategory(getIt()),
                            update: UpdateCategory(getIt()),
                            watchCategories: WatchCategories(getIt()),
                            initialParentId:
                                state.uri.queryParameters['parent'],
                            initialType:
                                state.uri.queryParameters['type'] ==
                                    TransactionType.income.name
                                ? TransactionType.income
                                : TransactionType.expense,
                          ),
                          child: CategoryFormPage(onDone: context.pop),
                        ),
                      ),
                      GoRoute(
                        path: AppRoutes.editCategory,
                        name: AppRouteNames.editCategory,
                        parentNavigatorKey: rootKey,
                        builder: (context, state) => CategoryEditLoader(
                          load: () =>
                              GetCategory(getIt())(state.pathParameters['id']!),
                          builder: (category) => BlocProvider(
                            create: (_) => CategoryFormCubit(
                              create: CreateCategory(getIt()),
                              update: UpdateCategory(getIt()),
                              watchCategories: WatchCategories(getIt()),
                              existing: category,
                            ),
                            child: CategoryFormPage(onDone: context.pop),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

Widget _transactionForm(BuildContext context, String? id) => BlocProvider(
  create: (_) => TransactionFormBloc(
    add: AddTransaction(getIt()),
    update: UpdateTransaction(getIt()),
    delete: DeleteTransaction(getIt()),
    get: GetTransaction(getIt()),
    watchWallets: WatchWallets(getIt()),
    watchCategories: WatchCategories(getIt()),
  )..add(TransactionFormStarted(transactionId: id)),
  child: TransactionFormPage(onDone: context.pop),
);
