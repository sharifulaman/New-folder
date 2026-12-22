import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/core/dates.dart';
import 'package:takzo/core/money_rules.dart';
import 'package:takzo/data/database.dart';
import 'package:takzo/data/entry_repository.dart';

void main() {
  late AppDatabase db;
  late EntryRepository repo;

  setUp(() {
    db = AppDatabase.memory();
    repo = EntryRepository(db);
  });
  tearDown(() => db.close());

  Future<int> cashId() async => (await db.select(db.accounts).get()).single.id;

  test('Cash exists from the first start', () async {
    final a = (await db.select(db.accounts).get()).single;
    expect(a.kind, AccountKind.cash);
  });

  test('Rickshaw 80 shows up in today and in all entries', () async {
    final cash = await cashId();
    await repo.add(kind: EntryKind.expense, amount: 8000, accountId: cash, category: 'transport', title: 'Rickshaw');
    final start = dayStart(DateTime.now());
    final today = await repo.watchBetween(start, start.add(const Duration(days: 1))).first;
    expect(today.single.title, 'Rickshaw');
    expect(spentOf(today), 8000);
    expect((await repo.watchAll().first).length, 1);
  });

  test('transfers are never counted as spending', () async {
    final cash = await cashId();
    await repo.add(kind: EntryKind.transfer, amount: 200000, accountId: cash, title: 'ATM');
    await repo.add(kind: EntryKind.expense, amount: 5000, fee: 500, accountId: cash, title: 'Tea');
    expect(spentOf(await repo.watchAll().first), 5500);
  });

  test('delete then undo brings the same entry back', () async {
    final cash = await cashId();
    final id = await repo.add(kind: EntryKind.expense, amount: 100, accountId: cash, title: 'x');
    final e = (await repo.getOne(id))!;
    await repo.delete(id);
    expect(await repo.getOne(id), isNull);
    await repo.restore(e);
    expect((await repo.getOne(id))!.title, 'x');
  });

  test('filter and search', () async {
    final cash = await cashId();
    await repo.add(kind: EntryKind.expense, amount: 25000, accountId: cash, title: 'Lunch');
    await repo.add(kind: EntryKind.income, amount: 4500000, accountId: cash, title: 'Salary');
    final all = await repo.watchAll().first;
    expect(filterEntries(all, filter: EntryFilter.spent).single.title, 'Lunch');
    expect(filterEntries(all, query: 'sal').single.title, 'Salary');
    expect(filterEntries(all, query: '250').single.title, 'Lunch');
  });

  test('Dhaka day starts at 18:00 UTC the evening before', () {
    final t = DateTime.utc(2026, 12, 22, 20, 0); // 02:00 on 23 Dec in Dhaka
    expect(dayStart(t), DateTime.utc(2026, 12, 22, 18));
  });
}
