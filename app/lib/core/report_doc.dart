import '../data/database.dart';
import 'categories.dart';
import 'dates.dart';
import 'money.dart';
import 'report_math.dart';

/// Everything printed on the PDF report, worked out once. Pure code: no Flutter.
/// Never holds a full card or account number: accounts are shown by bank name only.

class DocBar {
  const DocBar(this.label, this.paisa);
  final String label;
  final int paisa;
}

class DocCategory {
  const DocCategory(this.category, this.paisa, this.percent, {this.budget = 0});
  final Category category;
  final int paisa;
  final int percent;
  final int budget;
}

class DocRow {
  const DocRow(this.date, this.title, this.account, this.paisa);
  final String date;
  final String title;
  final String account;
  final int paisa;
}

class DocStat {
  const DocStat(this.label, this.value);
  final String label;
  final String value;
}

class ReportDoc {
  ReportDoc({
    required this.title,
    required this.userName,
    required this.range,
    required this.stats,
    required this.bars,
    required this.categories,
    required this.total,
    required this.rows,
    required this.bangla,
  });
  final String title;
  final String userName;
  final String range;
  final List<DocStat> stats;
  final List<DocBar> bars;
  final List<DocCategory> categories;
  final String total;
  final List<DocRow> rows;
  final bool bangla;

  static const rowsPerPage = 22;

  /// Summary page, then one page per [rowsPerPage] expenses when the full list is on.
  int get pageCount => 1 + (rows.length / rowsPerPage).ceil();

  List<DocRow> rowsOnPage(int page) {
    if (page == 0) return const [];
    final from = (page - 1) * rowsPerPage;
    return rows.sublist(from, (from + rowsPerPage).clamp(0, rows.length));
  }

  String pageLabel(int page) => bangla
      ? 'পৃষ্ঠা ${toBanglaDigits('${page + 1}')} / ${toBanglaDigits('$pageCount')}'
      : 'Page ${page + 1} of $pageCount';
}

String _money(int paisa, bool bn) => '${bn ? '৳' : 'Tk'} ${formatWhole(paisa, bangla: bn)}';

const _dayWords = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _bnDays = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহস্পতি', 'শুক্র', 'শনি', 'রবি'];
const _monShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _bnMonShort = ['জানু', 'ফেব', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টে', 'অক্টো', 'নভে', 'ডিসে'];

String _bnDigits(String s, bool bn) => bn ? toBanglaDigits(s) : s;

/// [accountName] gives the bank name for an account id (no digits). [all] is every entry.
ReportDoc buildReportDoc({
  required ReportData report,
  required List<Entry> all,
  required String userName,
  required bool bangla,
  required bool includeAll,
  required String Function(int accountId) accountName,
  int Function(String categoryKey)? categoryBudget,
}) {
  final weekly = report.period == ReportPeriod.week;
  final from = report.bars.first.start;
  final to = report.bars.last.end;
  final days = to.difference(from).inDays.clamp(1, 366);

  // Spending per Dhaka day, for "highest day".
  final perDay = <String, int>{};
  final inRange = <Entry>[];
  for (final e in all) {
    if (e.amount <= 0 || e.happenedAt.isBefore(from) || !e.happenedAt.isBefore(to)) continue;
    inRange.add(e);
    if (e.kind == EntryKind.expense) {
      final w = toDhaka(e.happenedAt);
      final k = '${w.year}-${w.month}-${w.day}';
      perDay[k] = (perDay[k] ?? 0) + e.amount + e.fee;
    }
  }
  String? topDay;
  perDay.forEach((k, v) {
    if (topDay == null || v > perDay[topDay]!) topDay = k;
  });

  String dayLabel(DateTime wall) {
    final d = _bnDigits('${wall.day}', bangla);
    return '$d ${bangla ? _bnMonShort[wall.month - 1] : _monShort[wall.month - 1]}';
  }

  final stats = <DocStat>[
    DocStat(bangla ? 'খরচ' : 'Spent', _money(report.total, bangla)),
    DocStat(bangla ? 'প্রতিদিন' : 'Each day', _money((report.total / days).round(), bangla)),
    if (!weekly && report.moneyIn > 0 && report.saved > 0)
      DocStat(bangla ? 'সঞ্চয়' : 'Saved', _money(report.saved, bangla))
    else if (topDay != null)
      DocStat(bangla ? 'সবচেয়ে বেশি' : 'Highest day', _money(perDay[topDay]!, bangla))
    else
      DocStat(bangla ? 'সবচেয়ে বেশি' : 'Highest day', _money(0, bangla)),
  ];

  final cats = report.categories;
  final rows = <DocRow>[];
  if (includeAll) {
    final spent = inRange.where((e) => e.kind == EntryKind.expense).toList()
      ..sort((a, b) => a.happenedAt.compareTo(b.happenedAt));
    for (final e in spent) {
      rows.add(DocRow(
        dayLabel(toDhaka(e.happenedAt)),
        e.title,
        accountName(e.accountId).replaceAll(RegExp(r'\s*··\S+'), ''),
        e.amount + e.fee,
      ));
    }
  }

  return ReportDoc(
    title: weekly ? (bangla ? 'সাপ্তাহিক সারসংক্ষেপ' : 'Weekly summary') : (bangla ? 'মাসিক সারসংক্ষেপ' : 'Monthly summary'),
    userName: userName,
    range: bangla ? '${dayLabel(toDhaka(from))} – ${dayLabel(toDhaka(to).subtract(const Duration(days: 1)))}' : report.rangeLabel,
    stats: stats,
    bars: [
      for (final b in report.bars)
        DocBar(
          bangla && weekly ? _bnDays[_dayWords.indexOf(b.label)] : _bnDigits(b.label, bangla),
          b.total,
        ),
    ],
    categories: [
      for (final c in cats)
        DocCategory(c.key, c.value, report.total == 0 ? 0 : (c.value * 100 / report.total).round(),
            budget: categoryBudget?.call(c.key.name) ?? 0),
    ],
    total: _money(report.total, bangla),
    rows: rows,
    bangla: bangla,
  );
}
