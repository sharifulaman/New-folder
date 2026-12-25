import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

@DriftDatabase(tables: [Accounts, Entries, MerchantRules, Goals, GoalDeposits, Cards, SmsSeen, CustomCategories, Subcategories])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the real, encrypted database file. [key] comes from Android Keystore.
  factory AppDatabase.encrypted(String key) => AppDatabase(_openEncrypted(key));

  /// In-memory database for tests.
  factory AppDatabase.memory() => AppDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          // Cash always exists, so "Cash only" works from the first minute.
          await into(accounts).insert(
              AccountsCompanion.insert(bankId: 'cash', kind: AccountKind.cash));
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(customCategories);
            await m.createTable(subcategories);
          }
        },
        beforeOpen: (details) async => customStatement('PRAGMA foreign_keys = ON'),
      );
}

LazyDatabase _openEncrypted(String key) => LazyDatabase(() async {
      final dir = await getApplicationSupportDirectory();
      final file = File(p.join(dir.path, 'takzo.db'));
      return NativeDatabase.createInBackground(
        file,
        setup: (raw) {
          // Key must be the very first statement. Hex form avoids quoting problems.
          raw.execute("PRAGMA key = \"x'$key'\"");
          // The SMS worker and the app can both open the file. Wait instead of failing.
          raw.execute('PRAGMA busy_timeout = 5000');
          // Fail loudly if this is plain SQLite and not the encrypted build.
          if (raw.select('PRAGMA cipher').isEmpty) {
            throw StateError('Encrypted SQLite build is not loaded');
          }
        },
      );
    });
