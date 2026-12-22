import 'dart:math';

import 'package:drift/drift.dart';

import '../core/card_format.dart';
import '../vault/card_secrets.dart';
import 'database.dart';

/// What the user types in the "Add card" form. No CVV, PIN or OTP field exists, on purpose.
class CardInput {
  const CardInput({
    required this.bankId,
    required this.type,
    required this.network,
    required this.number,
    required this.nameOnCard,
    required this.expiry,
    this.billDay,
    this.payDay,
    this.limit,
    this.helpline,
  });
  final String bankId;
  final String type; // credit | debit
  final String network; // Visa | Mastercard | Amex | UnionPay | Other
  final String number;
  final String nameOnCard;
  final String expiry; // MM/YY
  final int? billDay;
  final int? payDay;
  final int? limit; // paisa
  final String? helpline;
}

/// Cards table + the secret store. The database holds the last 4; the number is in secure storage.
class CardRepository {
  CardRepository(this._db, this._secrets);
  final AppDatabase _db;
  final CardSecrets _secrets;

  Stream<List<Card>> watchAll() => (_db.select(_db.cards)..orderBy([(c) => OrderingTerm.asc(c.id)])).watch();

  Future<int> add(CardInput c) async {
    final digits = cardDigits(c.number);
    final ref = 'card_${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(1 << 30)}';
    await _secrets.write(ref, digits);
    return _db.into(_db.cards).insert(CardsCompanion.insert(
          bankId: c.bankId,
          type: c.type,
          network: c.network,
          last4: digits.substring(digits.length - 4),
          nameOnCard: c.nameOnCard,
          expiry: c.expiry,
          billDay: Value(c.billDay),
          payDay: Value(c.payDay),
          limit: Value(c.limit),
          helpline: Value(c.helpline),
          secretRef: ref,
        ));
  }

  /// The full number, or null if it is gone.
  Future<String?> number(Card c) => _secrets.read(c.secretRef);

  Future<void> delete(Card c) async {
    await _secrets.delete(c.secretRef);
    await (_db.delete(_db.cards)..where((x) => x.id.equals(c.id))).go();
  }
}
