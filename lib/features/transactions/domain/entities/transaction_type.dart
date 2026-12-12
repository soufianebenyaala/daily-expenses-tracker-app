/// Whether money comes in or goes out. Stored as `income` / `expense`.
enum TransactionType {
  income,
  expense;

  static TransactionType fromName(String value) =>
      values.firstWhere((t) => t.name == value);
}
