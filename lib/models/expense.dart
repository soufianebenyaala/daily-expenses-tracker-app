/// A single expense entry.
///
/// Starter model: the fields here are a first guess and are expected to grow
/// (for example categories, notes, or currency) once requirements are known.
class Expense {
  Expense({
    required this.title,
    required this.amount,
    required this.date,
  });

  final String title;
  final double amount;
  final DateTime date;
}
