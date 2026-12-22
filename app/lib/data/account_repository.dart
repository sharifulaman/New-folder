
import 'package:drift/drift.dart';

import '../sms/sms_gate.dart';
import 'banks.dart';
import 'database.dart';

class AccountRepository {
  AccountRepository(this._db);
  final AppDatabase _db;

  Stream<List<Account>> watchActive() =>
      (_db.select(_db.accounts)..where((a) => a.archived.equals(false))).watch();

  Future<List<Account>> getActive() =>
      (_db.select(_db.accounts)..where((a) => a.archived.equals(false))).get();

  /// Adds one account for each chosen bank or wallet. Skips ones that already exist.
  Future<void> addBanks(Iterable<Bank> banks) async {
    final have = (await getActive()).map((a) => a.bankId).toSet();
    for (final b in banks) {
      if (have.contains(b.id)) continue;
      await _db.into(_db.accounts).insert(AccountsCompanion.insert(
            bankId: b.id,
            kind: b.isWallet ? AccountKind.wallet : AccountKind.bank,
          ));
    }
  }

  Future<Account?> cash() => (_db.select(_db.accounts)
        ..where((a) => a.kind.equals(AccountKind.cash.name))
        ..limit(1))
      .getSingleOrNull();

  /// Edit from the Accounts page: balance, and credit card type with its limit.
  Future<void> edit(int id, {int? balance, required AccountKind kind, int? creditLimit}) =>
      (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(AccountsCompanion(
        balance: Value(balance),
        balanceAt: Value(balance == null ? null : DateTime.now()),
        kind: Value(kind),
        creditLimit: Value(kind == AccountKind.credit ? creditLimit : null),
      ));

  /// The account for a bank name heard or typed ("Cash", "bKash", "BRAC Bank").
  /// Uses the one you already have; adds it when it is new.
  Future<Account> forBankName(String name, List<Bank> banks) async {
    if (name == 'Cash') return (await cash())!;
    final bank = matchBank(name, banks);
    if (bank == null) return (await cash())!;
    final have = (await getActive()).where((a) => a.bankId == bank.id);
    if (have.isNotEmpty) return have.first;
    await addBanks([bank]);
    return (await getActive()).firstWhere((a) => a.bankId == bank.id);
  }
}
