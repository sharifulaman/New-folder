import 'package:drift/drift.dart';

enum AccountKind { bank, wallet, cash, credit }

enum EntryKind { expense, income, transfer }

enum EntrySource { sms, voice, typed, email }

class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  /// Id from banks.json, or 'cash'.
  TextColumn get bankId => text()();
  TextColumn get kind => textEnum<AccountKind>()();
  TextColumn get last4 => text().nullable()();
  IntColumn get balance => integer().nullable()();
  DateTimeColumn get balanceAt => dateTime().nullable()();
  IntColumn get creditLimit => integer().nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@TableIndex(name: 'entries_happened_at', columns: {#happenedAt})
@TableIndex(name: 'entries_category', columns: {#category})
@TableIndex(name: 'entries_account', columns: {#accountId})
@TableIndex(name: 'entries_trx', columns: {#trxId})
class Entries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => textEnum<EntryKind>()();
  IntColumn get amount => integer()();
  IntColumn get fee => integer().withDefault(const Constant(0))();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get toAccountId => integer().nullable().references(Accounts, #id)();
  TextColumn get category => text().withDefault(const Constant('other'))();
  TextColumn get title => text()();
  DateTimeColumn get happenedAt => dateTime()();
  TextColumn get source => textEnum<EntrySource>()();
  TextColumn get trxId => text().nullable()();
  BoolColumn get needsCheck => boolean().withDefault(const Constant(false))();
  TextColumn get rawText => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class MerchantRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get matchText => text().unique()();
  TextColumn get category => text()();
  TextColumn get kind => textEnum<EntryKind>()();
  IntColumn get timesUsed => integer().withDefault(const Constant(1))();
}

class Goals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get type => text().withDefault(const Constant('other'))();
  IntColumn get price => integer()();
  IntColumn get saved => integer().withDefault(const Constant(0))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  DateTimeColumn get finishedAt => dateTime().nullable()();
}

class GoalDeposits extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get goalId => integer().references(Goals, #id)();
  IntColumn get amount => integer()();
  DateTimeColumn get at => dateTime()();
}

/// The full card number is NOT here. It lives in flutter_secure_storage under [secretRef].
class Cards extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get bankId => text()();
  TextColumn get type => text()();
  TextColumn get network => text()();
  TextColumn get last4 => text()();
  TextColumn get nameOnCard => text()();
  TextColumn get expiry => text()();
  IntColumn get billDay => integer().nullable()();
  IntColumn get payDay => integer().nullable()();
  IntColumn get limit => integer().nullable()();
  TextColumn get helpline => text().nullable()();
  TextColumn get secretRef => text()();
}

/// User-created categories beyond the 8 built-in ones.
class CustomCategories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get nameBn => text().withDefault(const Constant(''))();
  TextColumn get icon => text().withDefault(const Constant('label_outlined'))();
  IntColumn get color => integer()();
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// Item names under a category (built-in or custom) for autocomplete.
class Subcategories extends Table {
  IntColumn get id => integer().autoIncrement()();
  /// For built-in: the Category enum name. For custom: "custom_<id>".
  TextColumn get categoryKey => text()();
  TextColumn get name => text()();
  IntColumn get timesUsed => integer().withDefault(const Constant(1))();
}

/// Hash of sender + time + text, so the same SMS is never handled twice.
class SmsSeen extends Table {
  TextColumn get hash => text()();
  DateTimeColumn get handledAt => dateTime()();
  @override
  Set<Column> get primaryKey => {hash};
}
