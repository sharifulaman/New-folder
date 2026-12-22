import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/core/account_math.dart';
import 'package:takzo/core/categories.dart';
import 'package:takzo/core/dates.dart';
import 'package:takzo/core/month_summary.dart';
import 'package:takzo/core/money.dart';
import 'package:takzo/core/money_rules.dart';
import 'package:takzo/core/report_math.dart';
import 'package:takzo/data/database.dart';

int _id = 0;
// Dhaka wall time -> real instant.
DateTime at(int y, int m, int d, [int h = 12]) => fromDhaka(DateTime.utc(y, m, d, h));

Entry e(DateTime when, EntryKind kind, int taka, {String cat = 'other', int fee = 0, int acct = 1, int? to, bool check = false}) => Entry(
      id: ++_id, kind: kind, amount: taka * 100, fee: fee * 100, accountId: acct, toAccountId: to, category: cat,
      title: 't', happenedAt: when, source: EntrySource.typed, needsCheck: check, createdAt: when,
    );

void main() {
  final now = at(2026, 12, 22, 20); // Tuesday 22 December 2026

  test('week: last 7 days incl. today, bars Wed..Tue, split by category, transfers ignored', () {
    final list = [
      e(at(2026, 12, 16), EntryKind.expense, 500, cat: 'food'),
      e(at(2026, 12, 16), EntryKind.expense, 400, cat: 'transport'),
      e(at(2026, 12, 18), EntryKind.expense, 2000, cat: 'groceries', fee: 100),
      e(at(2026, 12, 22), EntryKind.expense, 1070, cat: 'groceries'),
      e(at(2026, 12, 21), EntryKind.transfer, 9999),
      e(at(2026, 12, 15), EntryKind.expense, 7777), // before the week
    ];
    final r = buildReport(list, ReportPeriod.week, now);
    expect(r.bars.map((b) => b.label), ['Wed', 'Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue']);
    expect(r.bars[0].total, 90000);
    expect(r.bars[2].total, 210000); // 2,000 + fee 100
    expect(r.bars[6].total, 107000);
    expect(r.bars[5].total, 0);
    expect(r.total, 407000);
    expect(r.rangeLabel, '16 to 22 December');
    expect(r.categories.first.key, Category.groceries);
  });

  test('week compares with the 7 days before: "8% less"', () {
    final list = [
      e(at(2026, 12, 20), EntryKind.expense, 920), // this week
      e(at(2026, 12, 12), EntryKind.expense, 1000), // week before
    ];
    final r = buildReport(list, ReportPeriod.week, now);
    expect(r.changePercent, -8);
  });

  test('no earlier data gives no comparison', () {
    expect(buildReport([e(at(2026, 12, 22), EntryKind.expense, 10)], ReportPeriod.week, now).changePercent, isNull);
  });

  test('month: bars 1-7, 8-14, 15-21, 22 and saved = money in - spent', () {
    final list = [
      e(at(2026, 12, 3), EntryKind.expense, 8900, cat: 'bills'),
      e(at(2026, 12, 10), EntryKind.expense, 9650),
      e(at(2026, 12, 20), EntryKind.expense, 8840),
      e(at(2026, 12, 22), EntryKind.expense, 1070),
      e(at(2026, 12, 1), EntryKind.income, 45000, cat: 'salary'),
    ];
    final r = buildReport(list, ReportPeriod.month, now);
    expect(r.bars.map((b) => b.label), ['1–7', '8–14', '15–21', '22']);
    expect(r.total, 2846000);
    expect(r.saved, 1654000);
    expect(formatWhole(r.total), '28,460');
    expect(r.rangeLabel, '1 to 22 December');
  });

  test('day: six 4-hour bars', () {
    final r = buildReport([e(at(2026, 12, 22, 13), EntryKind.expense, 250, cat: 'food')], ReportPeriod.day, now);
    expect(r.bars, hasLength(6));
    expect(r.bars[3].total, 25000); // 12p-4p
  });

  test('midnight in Dhaka belongs to the new day', () {
    final r = buildReport([e(fromDhaka(DateTime.utc(2026, 12, 22, 0, 5)), EntryKind.expense, 10)], ReportPeriod.week, now);
    expect(r.bars.last.total, 1000);
  });

  group('month summary and goals, sample data from section 9', () {
    final list = [
      e(at(2026, 12, 1), EntryKind.income, 45000, cat: 'salary'),
      e(at(2026, 12, 1), EntryKind.expense, 28460),
    ];
    test('saved 16,540, about 750 a day, phone in 60 days', () {
      final m = monthSummary(list, now);
      expect(m.moneyIn, 4500000);
      expect(m.moneyOut, 2846000);
      expect(m.saved, 1654000);
      expect(m.daysPassed, 22);
      expect(m.perDay, 75000);
      expect(m.enoughData, isTrue);
      expect(daysForGoal(price: 6000000, saved: 1500000, perDay: m.perDay), 60);
    });
    test('headphones 4,500 need 6 days', () {
      expect(daysForGoal(price: 450000, saved: 0, perDay: 75000), 6);
    });
    test('first month: fewer than 7 days of data gives no date', () {
      final fresh = [e(at(2026, 12, 20), EntryKind.expense, 100)];
      final m = monthSummary(fresh, now);
      expect(m.dataDays, 3);
      expect(m.enoughData, isFalse);
    });
  });

  group('accounts', () {
    test('cash is counted from entries', () {
      final list = [
        e(at(2026, 12, 1), EntryKind.transfer, 2000, acct: 2, to: 1), // ATM into cash
        e(at(2026, 12, 2), EntryKind.expense, 80, acct: 1),
        e(at(2026, 12, 3), EntryKind.income, 500, acct: 1),
        e(at(2026, 12, 4), EntryKind.expense, 999, acct: 2), // not cash
      ];
      expect(cashBalance(list, 1), 242000 - 0);
    });
    test('credit card owed: buys add, bill payment subtracts', () {
      final card = Account(id: 5, bankId: 'prime-bank', kind: AccountKind.credit, balance: 1000000, archived: false, creditLimit: 8000000);
      final list = [
        e(at(2026, 12, 2), EntryKind.expense, 640, acct: 5),
        e(at(2026, 12, 3), EntryKind.transfer, 5000, acct: 2, to: 5),
      ];
      expect(creditOwed(list, card), 1000000 + 64000 - 500000);
    });
  });
}
