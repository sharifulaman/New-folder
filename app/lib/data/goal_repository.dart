import 'package:drift/drift.dart';

import 'database.dart';

/// Goals run one after another: the one with the lowest position that is not finished is the current one.
class GoalRepository {
  GoalRepository(this._db);
  final AppDatabase _db;

  Stream<List<Goal>> watchAll() =>
      (_db.select(_db.goals)..orderBy([(g) => OrderingTerm.asc(g.position), (g) => OrderingTerm.asc(g.id)])).watch();

  Future<Goal?> getOne(int id) => (_db.select(_db.goals)..where((g) => g.id.equals(id))).getSingleOrNull();

  Future<int> add({required String name, required String type, required int price, int saved = 0}) async {
    final last = await (_db.select(_db.goals)..orderBy([(g) => OrderingTerm.desc(g.position)])..limit(1)).getSingleOrNull();
    return _db.into(_db.goals).insert(GoalsCompanion.insert(
          name: name,
          type: Value(type),
          price: price,
          saved: Value(saved),
          position: Value((last?.position ?? -1) + 1),
          finishedAt: Value(saved >= price ? DateTime.now() : null),
        ));
  }

  /// Moves money to a goal. Returns the deposit id, for Undo.
  Future<int> deposit(int goalId, int amount) => _db.transaction(() async {
        final g = (await getOne(goalId))!;
        final id = await _db.into(_db.goalDeposits).insert(
            GoalDepositsCompanion.insert(goalId: goalId, amount: amount, at: DateTime.now()));
        final saved = g.saved + amount;
        await (_db.update(_db.goals)..where((x) => x.id.equals(goalId))).write(GoalsCompanion(
          saved: Value(saved),
          finishedAt: Value(saved >= g.price ? (g.finishedAt ?? DateTime.now()) : null),
        ));
        return id;
      });

  Future<void> undoDeposit(int depositId) => _db.transaction(() async {
        final d = await (_db.select(_db.goalDeposits)..where((x) => x.id.equals(depositId))).getSingleOrNull();
        if (d == null) return;
        final g = (await getOne(d.goalId))!;
        final saved = g.saved - d.amount;
        await (_db.delete(_db.goalDeposits)..where((x) => x.id.equals(depositId))).go();
        await (_db.update(_db.goals)..where((x) => x.id.equals(g.id))).write(GoalsCompanion(
          saved: Value(saved < 0 ? 0 : saved),
          finishedAt: Value(saved >= g.price ? g.finishedAt : null),
        ));
      });

  Future<void> delete(int id) => _db.transaction(() async {
        await (_db.delete(_db.goalDeposits)..where((d) => d.goalId.equals(id))).go();
        await (_db.delete(_db.goals)..where((g) => g.id.equals(id))).go();
      });
}
