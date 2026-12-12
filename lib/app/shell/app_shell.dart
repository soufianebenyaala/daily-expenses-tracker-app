import 'package:daily_expenses_tracker/app/router/app_routes.dart';
import 'package:daily_expenses_tracker/features/transactions/presentation/pages/transaction_form_page.dart';
import 'package:daily_expenses_tracker/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Five-tab shell with a persistent add-transaction button (T16).
///
/// Each tab keeps its own navigation stack. System back on a tab other than
/// Home returns to Home first instead of closing the app.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _onTabSelected(int index) {
    // Tapping the current tab again pops it back to its first page.
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onHome = navigationShell.currentIndex == 0;

    return PopScope(
      canPop: onHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !onHome) navigationShell.goBranch(0);
      },
      child: Scaffold(
        body: navigationShell,
        floatingActionButton: FloatingActionButton(
          heroTag: 'add-transaction',
          tooltip: l10n.addTransaction,
          onPressed: () async {
            final result = await context.pushNamed<TransactionFormResult>(
              AppRouteNames.newTransaction,
            );
            if (result != null && context.mounted) {
              showTransactionResult(context, result);
            }
          },
          child: const Icon(Icons.add),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onTabSelected,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: l10n.tabHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              selectedIcon: const Icon(Icons.receipt_long),
              label: l10n.tabTransactions,
            ),
            NavigationDestination(
              icon: const Icon(Icons.pie_chart_outline),
              selectedIcon: const Icon(Icons.pie_chart),
              label: l10n.tabStatistics,
            ),
            NavigationDestination(
              icon: const Icon(Icons.savings_outlined),
              selectedIcon: const Icon(Icons.savings),
              label: l10n.tabBudgets,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: l10n.tabSettings,
            ),
          ],
        ),
      ),
    );
  }
}
