import 'package:drift/drift.dart';

import 'database.dart';

/// Remembered answers: "this person or shop is always Family".
class RuleRepository {
  RuleRepository(this._db);
  final AppDatabase _db;

  Future<MerchantRule?> find(String key) =>
      (_db.select(_db.merchantRules)..where((r) => r.matchText.equals(key))).getSingleOrNull();

  /// Saves the answer. Returns what was there before, so Undo can put it back.
  Future<MerchantRule?> remember(String key, String category, EntryKind kind) async {
    final before = await find(key);
    if (before == null) {
      await _db.into(_db.merchantRules).insert(
          MerchantRulesCompanion.insert(matchText: key, category: category, kind: kind));
    } else {
      await (_db.update(_db.merchantRules)..where((r) => r.matchText.equals(key))).write(
          MerchantRulesCompanion(
              category: Value(category), kind: Value(kind), timesUsed: Value(before.timesUsed + 1)));
    }
    return before;
  }

  Future<void> undoRemember(String key, MerchantRule? before) async {
    if (before == null) {
      await (_db.delete(_db.merchantRules)..where((r) => r.matchText.equals(key))).go();
    } else {
      await _db.into(_db.merchantRules).insert(before, mode: InsertMode.insertOrReplace);
    }
  }

  Future<void> countUse(MerchantRule r) =>
      (_db.update(_db.merchantRules)..where((x) => x.id.equals(r.id)))
          .write(MerchantRulesCompanion(timesUsed: Value(r.timesUsed + 1)));
}
