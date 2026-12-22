import '../data/database.dart';
import 'dates.dart';
import 'money_rules.dart';

/// "December so far": money in, money out, saved, saved a day.
class MonthSummary {
  const MonthSummary({
    required this.moneyIn,
    required this.moneyOut,
    required this.daysPassed,
    required this.dataDays,
  });
  final int moneyIn;
  final int moneyOut;

  /// Days of this month that have passed, but no more than the days we have data for.
  final int daysPassed;

  /// Days since the first entry (1 on the first day).
  final int dataDays;

  int get saved => moneyIn - moneyOut;
  int get perDay => savingPerDay(savedThisMonth: saved, daysPassed: daysPassed);

  /// Section 9: with fewer than 7 days of data the app does not show a date.
  bool get enoughData => dataDays >= 7;
}

MonthSummary monthSummary(List<Entry> all, DateTime now) {
  final today = dayStart(now);
  final wall = toDhaka(today);
  final from = fromDhaka(DateTime.utc(wall.year, wall.month, 1));
  var inn = 0, out = 0;
  DateTime? first;
  for (final e in all) {
    if (e.amount == 0) continue;
    if (first == null || e.happenedAt.isBefore(first)) first = e.happenedAt;
    if (e.happenedAt.isBefore(from) || !e.happenedAt.isBefore(today.add(const Duration(days: 1)))) continue;
    if (e.kind == EntryKind.income) inn += e.amount;
    if (e.kind == EntryKind.expense) out += e.amount + e.fee;
  }
  final dataDays = first == null ? 0 : today.difference(dayStart(first)).inDays + 1;
  final monthDays = wall.day;
  final passed = dataDays == 0 ? 0 : (dataDays < monthDays ? dataDays : monthDays);
  return MonthSummary(moneyIn: inn, moneyOut: out, daysPassed: passed, dataDays: dataDays);
}
