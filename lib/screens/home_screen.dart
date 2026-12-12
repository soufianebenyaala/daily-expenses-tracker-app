import 'package:daily_expenses_tracker/models/expense.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder home screen: lists today's expenses and lets you add one.
///
/// Expenses are kept in memory only, so they are lost when the app restarts.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<Expense> _expenses = [];

  double get _total => _expenses.fold(0, (sum, e) => sum + e.amount);

  Future<void> _addExpense() async {
    final expense = await showDialog<Expense>(
      context: context,
      builder: (_) => const _AddExpenseDialog(),
    );
    if (expense != null) {
      setState(() => _expenses.insert(0, expense));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Daily Expenses')),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: ListTile(
              title: const Text("Today's total"),
              trailing: Text(
                _total.toStringAsFixed(2),
                key: const Key('total'),
                style: theme.textTheme.headlineSmall,
              ),
            ),
          ),
          Expanded(
            child: _expenses.isEmpty
                ? const Center(
                    child: Text('No expenses yet. Tap + to add one.'),
                  )
                : ListView.builder(
                    itemCount: _expenses.length,
                    itemBuilder: (context, i) {
                      final e = _expenses[i];
                      return ListTile(
                        title: Text(e.title),
                        trailing: Text(e.amount.toStringAsFixed(2)),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addExpense,
        tooltip: 'Add expense',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _AddExpenseDialog extends StatefulWidget {
  const _AddExpenseDialog();

  @override
  State<_AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<_AddExpenseDialog> {
  final _title = TextEditingController();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final amount = double.tryParse(_amount.text.replaceAll(',', '.'));
    if (_title.text.trim().isEmpty || amount == null || amount <= 0) return;
    Navigator.of(context).pop(
      Expense(title: _title.text.trim(), amount: amount, date: DateTime.now()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New expense'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('titleField'),
            controller: _title,
            decoration: const InputDecoration(labelText: 'What was it?'),
          ),
          TextField(
            key: const Key('amountField'),
            controller: _amount,
            decoration: const InputDecoration(labelText: 'Amount'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Add')),
      ],
    );
  }
}
