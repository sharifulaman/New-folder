import 'package:drift/drift.dart';

import '../core/dates.dart';
import 'database.dart';

enum EntryFilter { all, spent, received, moved }

/// Everything the screens need about entries. Screens never touch SQL.
class EntryRepository {
  EntryRepository(this._db);
  final AppDatabase _db;

  Stream<List<Entry>> watchBetween(DateTime from, DateTime to) {
    final q = _db.select(_db.entries)
      ..where((e) =>
          e.happenedAt.isBiggerOrEqualValue(from) &
          e.happenedAt.isSmallerThanValue(to) &
          e.amount.isBiggerThanValue(0))
      ..orderBy([(e) => OrderingTerm.desc(e.happenedAt)]);
    return q.watch();
  }

  Stream<List<Entry>> watchAll() {
    final q = _db.select(_db.entries)
      ..where((e) => e.amount.isBiggerThanValue(0))
      ..orderBy([(e) => OrderingTerm.desc(e.happenedAt)]);
    return q.watch();
  }

  /// Everything the app is not sure about, newest first. Includes unread messages (amount 0).
  Stream<List<Entry>> watchNeedsCheck() {
    final q = _db.select(_db.entries)
      ..where((e) => e.needsCheck.equals(true))
      ..orderBy([(e) => OrderingTerm.desc(e.happenedAt)]);
    return q.watch();
  }

  Stream<Entry?> watchOne(int id) =>
      (_db.select(_db.entries)..where((e) => e.id.equals(id))).watchSingleOrNull();

  Future<Entry?> getOne(int id) =>
      (_db.select(_db.entries)..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<int> add({
    required EntryKind kind,
    required int amount,
    required int accountId,
    int? toAccountId,
    String category = 'other',
    required String title,
    DateTime? at,
    EntrySource source = EntrySource.typed,
    int fee = 0,
  }) =>
      _db.into(_db.entries).insert(EntriesCompanion.insert(
            kind: kind,
            amount: amount,
            accountId: accountId,
            toAccountId: Value(toAccountId),
            category: Value(category),
            title: title,
            happenedAt: at ?? DateTime.now(),
            source: source,
            fee: Value(fee),
          ));

  Future<void> update(Entry e) => _db.update(_db.entries).replace(e);

  Future<void> delete(int id) =>
      (_db.delete(_db.entries)..where((e) => e.id.equals(id))).go();

  /// Undo a delete: put the same row back with the same id.
  Future<void> restore(Entry e) =>
      _db.into(_db.entries).insert(e, mode: InsertMode.insertOrReplace);
}

/// Filtering and grouping for All entries. Pure, so it is easy to test.
List<Entry> filterEntries(
  List<Entry> all, {
  EntryFilter filter = EntryFilter.all,
  String query = '',
  String Function(int accountId)? accountName,
}) {
  final q = query.trim().toLowerCase();
  return all.where((e) {
    final okKind = switch (filter) {
      EntryFilter.all => true,
      EntryFilter.spent => e.kind == EntryKind.expense,
      EntryFilter.received => e.kind == EntryKind.income,
      EntryFilter.moved => e.kind == EntryKind.transfer,
    };
    if (!okKind) return false;
    if (q.isEmpty) return true;
    final amountText = (e.amount ~/ 100).toString();
    return e.title.toLowerCase().contains(q) ||
        amountText.contains(q.replaceAll(',', '')) ||
        (accountName?.call(e.accountId).toLowerCase().contains(q) ?? false);
  }).toList();
}

/// Groups newest-first entries by Dhaka day. Keys are day starts.
Map<DateTime, List<Entry>> groupByDay(List<Entry> entries) {
  final out = <DateTime, List<Entry>>{};
  for (final e in entries) {
    out.putIfAbsent(dayStart(e.happenedAt), () => []).add(e);
  }
  return out;
}
