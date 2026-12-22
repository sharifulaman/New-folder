import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takzo/backup/backup.dart';
import 'package:takzo/core/account_math.dart';
import 'package:takzo/core/month_summary.dart';
import 'package:takzo/core/report_math.dart';
import 'package:takzo/data/database.dart';

import 'phase3_test.dart' show at, seed;

void main() {
  test('Phase 5 done-when: a backup from one phone opens on another with the same totals', () async {
    SharedPreferences.setMockInitialValues({'dailyLimit': 200000, 'userName': 'Sample User', 'goalLess_1': 5000, 'smsOn': true});
    final prefsA = await SharedPreferences.getInstance();
    final phoneA = AppDatabase.memory();
    await seed(phoneA);

    final data = await exportAll(phoneA, prefsA);
    final file = await lockBackup(data, 'correct horse 42', iterations: 1000);

    // The file is locked: no amounts or names can be read in it.
    final text = String.fromCharCodes(file);
    expect(text.contains('Salary'), isFalse);
    expect(text.contains('brac-bank'), isFalse);

    // Wrong password: nothing opens.
    expect(() => unlockBackup(file, 'wrong'), throwsA(isA<WrongPasswordException>()));

    // Phone B: has its own data first, which the backup replaces.
    SharedPreferences.setMockInitialValues({});
    final prefsB = await SharedPreferences.getInstance();
    final phoneB = AppDatabase.memory();
    await phoneB.into(phoneB.entries).insert(EntriesCompanion.insert(
        kind: EntryKind.expense, amount: 99900, accountId: 1, title: 'Old', happenedAt: at(5), source: EntrySource.typed));

    await importAll(phoneB, prefsB, await unlockBackup(file, 'correct horse 42'));

    final a = await phoneA.select(phoneA.entries).get();
    final b = await phoneB.select(phoneB.entries).get();
    expect(b.length, a.length);
    final now = at(22, 20);
    for (final p in ReportPeriod.values) {
      expect(buildReport(b, p, now).total, buildReport(a, p, now).total);
    }
    expect(monthSummary(b, now).saved, monthSummary(a, now).saved);
    expect(buildReport(b, ReportPeriod.month, now).total, 2846000);
    expect(cashBalance(b, 1), cashBalance(a, 1));
    expect((await phoneB.select(phoneB.accounts).get()).map((x) => (x.bankId, x.balance)),
        (await phoneA.select(phoneA.accounts).get()).map((x) => (x.bankId, x.balance)));
    expect((await phoneB.select(phoneB.goals).get()).map((g) => g.saved), (await phoneA.select(phoneA.goals).get()).map((g) => g.saved));
    // Settings came along; the SMS switch did not (it needs permission on the new phone).
    expect(prefsB.getInt('dailyLimit'), 200000);
    expect(prefsB.getString('userName'), 'Sample User');
    expect(prefsB.getInt('goalLess_1'), 5000);
    expect(prefsB.getBool('smsOn'), isNull);
  });
}
