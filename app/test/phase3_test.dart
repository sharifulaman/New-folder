import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takzo/app/app.dart';
import 'package:takzo/core/dates.dart';
import 'package:takzo/data/database.dart';
import 'package:takzo/data/entry_repository.dart';
import 'package:takzo/data/goal_repository.dart';
import 'package:takzo/data/providers.dart';
import 'package:takzo/data/settings.dart';
import 'package:takzo/widgets/widgets.dart';

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 120)));
    await t.pump(const Duration(milliseconds: 500));
  }
}

DateTime at(int d, [int h = 12]) => fromDhaka(DateTime.utc(2026, 12, d, h));

/// The sample data behind the design pictures: spent 28,460, in 45,000, week of 16-22 December = 9,010.
Future<void> seed(AppDatabase db) async {
  Future<void> bank(String id, int balance, {String? last4, AccountKind kind = AccountKind.bank}) =>
      db.into(db.accounts).insert(AccountsCompanion.insert(
          bankId: id, kind: kind, last4: Value(last4), balance: Value(balance), balanceAt: Value(at(22, 19))));
  final brac = await db.into(db.accounts).insert(AccountsCompanion.insert(
      bankId: 'brac-bank', kind: AccountKind.bank, last4: const Value('2201'), balance: const Value(1840000), balanceAt: Value(at(22, 19))));
  await bank('nrbc-bank', 625000, last4: '4417');
  await bank('bkash', 132000, kind: AccountKind.wallet);
  await bank('nagad', 54000, kind: AccountKind.wallet);
  await db.into(db.accounts).insert(AccountsCompanion.insert(
      bankId: 'prime-bank', kind: AccountKind.credit, balance: const Value(1600000), creditLimit: const Value(8000000)));

  final repo = EntryRepository(db);
  Future<void> spend(int day, int taka) =>
      repo.add(kind: EntryKind.expense, amount: taka * 100, accountId: brac, category: 'groceries', title: 'Spend', at: at(day));
  await repo.add(kind: EntryKind.income, amount: 4500000, accountId: brac, category: 'salary', title: 'Salary', at: at(1));
  await spend(3, 8900);
  await spend(10, 9650);
  await spend(15, 900);
  for (final (d, t) in [(16, 900), (17, 1350), (18, 2100), (19, 760), (20, 1180), (21, 1650), (22, 1070)]) {
    await spend(d, t);
  }
  // Cash 760 = an ATM move, which is not income or spending.
  await repo.add(kind: EntryKind.transfer, amount: 76000, accountId: brac, toAccountId: 1, title: 'ATM', at: at(2));

  final goals = GoalRepository(db);
  await goals.add(name: 'New phone', type: 'gadget', price: 6000000, saved: 1500000);
  await goals.add(name: 'Headphones', type: 'gadget', price: 450000);
}

void main() {
  testWidgets('Phase 3 done-when: the sample data gives the numbers in the pictures', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'onboarded': true, 'seenIntro': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.memory();
    await tester.runAsync(() => seed(db));

    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        settingsProvider.overrideWithValue(AppSettings(prefs)),
        nowProvider.overrideWithValue(at(22, 20)), // Tuesday 22 December 2026, 8 PM
      ],
      child: const TakzoApp(),
    ));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);

    Future<void> goTo(String tab) async {
      await tester.tap(find.descendant(of: find.byType(AppBottomNav), matching: find.text(tab)));
      await settle(tester);
    }

    // Reports, week: 16 to 22 December, Tk 9,010, seven bars Wed..Tue.
    await goTo('Reports');
    expect(find.text('16 to 22 December'), findsOneWidget);
    expect(find.text('Tk 9,010'), findsOneWidget);

    // Tap Monday: the total and the list show only that day. Tap again to go back.
    final chart = tester.getRect(find.byType(StackedBarChart));
    final slot = chart.width / 7;
    await tester.tapAt(Offset(chart.left + slot * 5.5, chart.center.dy));
    await settle(tester);
    expect(find.text('Mon only'), findsOneWidget);
    expect(find.text('Tk 1,650'), findsOneWidget);
    await tester.tapAt(Offset(chart.left + slot * 5.5, chart.center.dy));
    await settle(tester);
    expect(find.text('Tk 9,010'), findsOneWidget);

    // Month: 1 to 22 December, Tk 28,460, saved 16,540.
    await tester.tap(find.text('Month'));
    await settle(tester);
    expect(find.text('1 to 22 December'), findsOneWidget);
    expect(find.text('Tk 28,460'), findsOneWidget);
    expect(find.text('Saved 16,540'), findsOneWidget);

    // Accounts: your own money Tk 27,270 and the credit card.
    await goTo('Accounts');
    expect(find.text('Tk 27,270'), findsOneWidget);
    expect(find.text('Tk 64,000 of 80,000 left'), findsOneWidget);
    expect(find.text('16,000'), findsOneWidget);

    // Goals: the phone says 60 days; "December so far" matches.
    await goTo('Goals');
    expect(find.text('60'), findsOneWidget);
    expect(find.text('Tk 15,000'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is PhoneFillPicture && w.percent == 25), findsOneWidget);
    expect(find.text('Next, 6 days after the new phone'), findsOneWidget);
    // Add savings opens a dialog; accept the default Tk 1,000.
    await tester.tap(find.text('+ Add savings'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Tk 16,000'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is PhoneFillPicture && w.percent == 26), findsOneWidget);

    // Scroll down to "December so far".
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await settle(tester);
    expect(find.text('December so far'), findsOneWidget);
    expect(find.text('45,000'), findsOneWidget);
    expect(find.text('28,460'), findsOneWidget);
    expect(find.text('16,540'), findsOneWidget);
    expect(find.text('750'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
  });
}
