import '../data/database.dart';
import 'categories.dart';
import 'dates.dart';

/// Reports maths. Pure code: no Flutter, no database. Only spending counts (expenses + fees).

enum ReportPeriod { day, week, month }

class ReportBar {
  ReportBar(this.label, this.start, this.end);
  final String label;
  final DateTime start; // inclusive
  final DateTime end; // exclusive
  final Map<Category, int> byCategory = {};
  int total = 0;

  void add(Category c, int paisa) {
    byCategory[c] = (byCategory[c] ?? 0) + paisa;
    total += paisa;
  }
}

class ReportData {
  ReportData({
    required this.period,
    required this.rangeLabel,
    required this.bars,
    required this.total,
    required this.previousTotal,
    required this.moneyIn,
  });
  final ReportPeriod period;
  final String rangeLabel;
  final List<ReportBar> bars;
  final int total;
  final int previousTotal;
  final int moneyIn;

  int get saved => moneyIn - total;

  /// Whole-period totals for each category, biggest first.
  List<MapEntry<Category, int>> get categories => _sorted(_sum(bars));

  /// "8% less" is -8, "12% more" is 12. Null when there is nothing to compare with.
  int? get changePercent =>
      previousTotal <= 0 ? null : (((total - previousTotal) * 100) / previousTotal).round();

  static Map<Category, int> _sum(Iterable<ReportBar> bars) {
    final m = <Category, int>{};
    for (final b in bars) {
      b.byCategory.forEach((c, v) => m[c] = (m[c] ?? 0) + v);
    }
    return m;
  }
}

List<MapEntry<Category, int>> sortedCategories(Map<Category, int> m) => _sorted(m);

List<MapEntry<Category, int>> _sorted(Map<Category, int> m) =>
    m.entries.where((e) => e.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));

int _spend(Entry e) => e.kind == EntryKind.expense ? e.amount + e.fee : 0;

int _totalBetween(List<Entry> all, DateTime from, DateTime to) {
  var t = 0;
  for (final e in all) {
    if (!e.happenedAt.isBefore(from) && e.happenedAt.isBefore(to)) t += _spend(e);
  }
  return t;
}

int _incomeBetween(List<Entry> all, DateTime from, DateTime to) {
  var t = 0;
  for (final e in all) {
    if (e.kind == EntryKind.income && e.amount > 0 && !e.happenedAt.isBefore(from) && e.happenedAt.isBefore(to)) {
      t += e.amount;
    }
  }
  return t;
}

DateTime _monthStart(DateTime wall) => fromDhaka(DateTime.utc(wall.year, wall.month, 1));

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

String _range(DateTime fromWall, DateTime toWall) {
  if (fromWall.month == toWall.month) {
    return '${fromWall.day} to ${toWall.day} ${_months[toWall.month - 1]}';
  }
  return '${fromWall.day} ${_months[fromWall.month - 1].substring(0, 3)} to ${toWall.day} ${_months[toWall.month - 1].substring(0, 3)}';
}

/// Builds everything the Reports page shows. [now] is a real instant.
ReportData buildReport(List<Entry> all, ReportPeriod period, DateTime now) {
  final today = dayStart(now);
  final tomorrow = today.add(const Duration(days: 1));
  final wallToday = toDhaka(today);

  late DateTime from;
  late List<ReportBar> bars;
  late String rangeLabel;
  late int previous;

  switch (period) {
    case ReportPeriod.day:
      from = today;
      const labels = ['12a', '4a', '8a', '12p', '4p', '8p'];
      bars = [
        for (var i = 0; i < 6; i++)
          ReportBar(labels[i], today.add(Duration(hours: i * 4)), today.add(Duration(hours: i * 4 + 4))),
      ];
      rangeLabel = longDayLabel(today);
      previous = _totalBetween(all, today.subtract(const Duration(days: 1)), today);
    case ReportPeriod.week:
      from = today.subtract(const Duration(days: 6));
      bars = [
        for (var i = 0; i < 7; i++)
          ReportBar(
            _weekdays[toDhaka(from.add(Duration(days: i))).weekday - 1],
            from.add(Duration(days: i)),
            from.add(Duration(days: i + 1)),
          ),
      ];
      rangeLabel = _range(toDhaka(from), wallToday);
      previous = _totalBetween(all, from.subtract(const Duration(days: 7)), from);
    case ReportPeriod.month:
      from = _monthStart(wallToday);
      bars = [];
      for (var d = 1; d <= wallToday.day; d += 7) {
        final last = (d + 6 < wallToday.day) ? d + 6 : wallToday.day;
        bars.add(ReportBar(
          d == last ? '$d' : '$d–$last',
          from.add(Duration(days: d - 1)),
          from.add(Duration(days: last)),
        ));
      }
      rangeLabel = _range(toDhaka(from), wallToday);
      // Same number of days of the month before.
      final prevMonth = wallToday.month == 1 ? DateTime.utc(wallToday.year - 1, 12, 1) : DateTime.utc(wallToday.year, wallToday.month - 1, 1);
      final prevFrom = fromDhaka(prevMonth);
      final prevDays = DateTime.utc(prevMonth.year, prevMonth.month + 1, 0).day;
      final take = wallToday.day < prevDays ? wallToday.day : prevDays;
      previous = _totalBetween(all, prevFrom, prevFrom.add(Duration(days: take)));
  }

  for (final e in all) {
    final s = _spend(e);
    if (s == 0 || e.happenedAt.isBefore(from) || !e.happenedAt.isBefore(tomorrow)) continue;
    for (final b in bars) {
      if (!e.happenedAt.isBefore(b.start) && e.happenedAt.isBefore(b.end)) {
        b.add(Category.fromId(e.category), s);
        break;
      }
    }
  }

  return ReportData(
    period: period,
    rangeLabel: rangeLabel,
    bars: bars,
    total: bars.fold(0, (a, b) => a + b.total),
    previousTotal: previous,
    moneyIn: _incomeBetween(all, from, tomorrow),
  );
}
