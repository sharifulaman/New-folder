import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/core/goal_plan.dart';
import 'package:takzo/data/database.dart';
import 'package:takzo/data/goal_repository.dart';

void main() {
  late AppDatabase db;
  late GoalRepository repo;
  setUp(() {
    db = AppDatabase.memory();
    repo = GoalRepository(db);
  });
  tearDown(() => db.close());

  test('Add Tk 1,000 moves money to the goal, and Undo takes it back', () async {
    final id = await repo.add(name: 'Phone', type: 'gadget', price: 6000000, saved: 1500000);
    final dep = await repo.deposit(id, 100000);
    expect((await repo.getOne(id))!.saved, 1600000);
    await repo.undoDeposit(dep);
    expect((await repo.getOne(id))!.saved, 1500000);
  });

  test('a goal that reaches its price is finished, and Undo reopens it', () async {
    final id = await repo.add(name: 'Headphones', type: 'gadget', price: 450000, saved: 400000);
    final dep = await repo.deposit(id, 100000);
    expect((await repo.getOne(id))!.finishedAt, isNotNull);
    await repo.undoDeposit(dep);
    expect((await repo.getOne(id))!.finishedAt, isNull);
  });

  test('goals keep their order: the first one is the current goal', () async {
    await repo.add(name: 'Phone', type: 'gadget', price: 1);
    await repo.add(name: 'Headphones', type: 'gadget', price: 1);
    expect((await repo.watchAll().first).map((g) => g.name), ['Phone', 'Headphones']);
  });

  test('deleting a goal removes its deposits too', () async {
    final id = await repo.add(name: 'Phone', type: 'gadget', price: 100);
    await repo.deposit(id, 10);
    await repo.delete(id);
    expect(await db.select(db.goalDeposits).get(), isEmpty);
    expect(await repo.getOne(id), isNull);
  });

  group('goal plan', () {
    final today = DateTime.utc(2026, 12, 22);
    test('phone: 60 days, date is today + 60', () {
      final p = planFor(price: 6000000, saved: 1500000, basePerDay: 75000, enoughData: true, today: today);
      expect(p.days, 60);
      expect(p.date, DateTime.utc(2027, 2, 20));
    });
    test('spending Tk 100 less each day makes it sooner', () {
      final p = planFor(price: 6000000, saved: 1500000, basePerDay: 75000, lessPerDay: 10000, enoughData: true, today: today);
      expect(p.days, 53); // 45,000 / 850
    });
    test('fewer than 7 days of data: no date', () {
      expect(planFor(price: 100, saved: 0, basePerDay: 50, enoughData: false, today: today).days, isNull);
    });
    test('not saving yet: no date', () {
      expect(planFor(price: 100, saved: 0, basePerDay: 0, enoughData: true, today: today).days, isNull);
    });
    test('already enough saved: 0 days', () {
      expect(planFor(price: 100, saved: 100, basePerDay: 50, enoughData: true, today: today).days, 0);
    });
  });
}
