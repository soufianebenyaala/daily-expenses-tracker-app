import 'package:equatable/equatable.dart';

/// A calendar month in the device's local time zone. Boundaries are local
/// midnights: [start] inclusive, [end] exclusive.
class Month extends Equatable implements Comparable<Month> {
  const Month(this.year, this.month)
    : assert(month >= 1 && month <= 12, 'month must be 1-12');

  factory Month.of(DateTime date) {
    final local = date.toLocal();
    return Month(local.year, local.month);
  }

  final int year;
  final int month;

  DateTime get start => DateTime(year, month);
  DateTime get end => DateTime(year, month + 1);

  Month get previous =>
      month == 1 ? Month(year - 1, 12) : Month(year, month - 1);
  Month get next => month == 12 ? Month(year + 1, 1) : Month(year, month + 1);

  bool contains(DateTime instant) {
    final local = instant.toLocal();
    return local.year == year && local.month == month;
  }

  @override
  int compareTo(Month other) => year != other.year
      ? year.compareTo(other.year)
      : month.compareTo(other.month);

  bool isAfter(Month other) => compareTo(other) > 0;

  @override
  List<Object?> get props => [year, month];

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}
