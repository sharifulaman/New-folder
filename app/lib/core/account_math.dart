import '../data/database.dart';

/// Cash in hand, counted from entries (there is no SMS for cash).
int cashBalance(List<Entry> entries, int cashId) {
  var t = 0;
  for (final e in entries) {
    if (e.amount == 0) continue;
    switch (e.kind) {
      case EntryKind.income:
        if (e.accountId == cashId) t += e.amount;
      case EntryKind.expense:
        if (e.accountId == cashId) t -= e.amount + e.fee;
      case EntryKind.transfer:
        if (e.accountId == cashId) t -= e.amount + e.fee;
        if (e.toAccountId == cashId) t += e.amount;
    }
  }
  return t;
}

/// What is owed on a credit card: what was owed at the start, plus buys, minus bill payments and refunds.
/// Credit card spending counts on the day you buy. Paying the bill is a transfer.
int creditOwed(List<Entry> entries, Account card) {
  var owe = card.balance ?? 0;
  for (final e in entries) {
    if (e.amount == 0) continue;
    if (e.kind == EntryKind.expense && e.accountId == card.id) owe += e.amount + e.fee;
    if (e.kind == EntryKind.income && e.accountId == card.id) owe -= e.amount;
    if (e.kind == EntryKind.transfer && e.toAccountId == card.id) owe -= e.amount;
  }
  return owe;
}
