import '../data/database.dart';

/// Pure money rules from section 9. No Flutter and no database in here, so they are easy to test.

/// Spent = expenses + fees. Transfers are never counted.
int spentOf(Iterable<Entry> entries) {
  var total = 0;
  for (final e in entries) {
    if (e.kind == EntryKind.expense) total += e.amount + e.fee;
  }
  return total;
}

int incomeOf(Iterable<Entry> entries) {
  var total = 0;
  for (final e in entries) {
    if (e.kind == EntryKind.income) total += e.amount;
  }
  return total;
}

/// Left today = daily limit - spent today. Can go negative.
int leftToday({required int dailyLimit, required int spentToday}) => dailyLimit - spentToday;

enum LimitStatus { fine, careful, over }

/// Green above 30% left, yellow at 30% or less, red when over.
LimitStatus limitStatus({required int dailyLimit, required int spentToday}) {
  final left = leftToday(dailyLimit: dailyLimit, spentToday: spentToday);
  if (left < 0) return LimitStatus.over;
  if (dailyLimit <= 0) return LimitStatus.over;
  return left * 10 > dailyLimit * 3 ? LimitStatus.fine : LimitStatus.careful;
}

/// Wallet picture: one note per full Tk 200 left (max 7), one coin per about Tk 20 of the rest.
({int notes, int coins}) walletContents(int leftPaisa) {
  if (leftPaisa <= 0) return (notes: 0, coins: 0);
  const note = 20000; // Tk 200
  const coin = 2000; // Tk 20
  final notes = (leftPaisa ~/ note).clamp(0, 7);
  final rest = notes == 7 ? 0 : leftPaisa % note;
  return (notes: notes, coins: (rest / coin).round().clamp(0, 9));
}

/// Saving a day = saved this month / days passed, rounded down to the nearest Tk 50.
int savingPerDay({required int savedThisMonth, required int daysPassed}) {
  if (daysPassed <= 0 || savedThisMonth <= 0) return 0;
  const step = 5000; // Tk 50
  return (savedThisMonth ~/ daysPassed) ~/ step * step;
}

/// Days for a goal = (price - saved) / saving a day, rounded up. Null when not saving yet.
int? daysForGoal({required int price, required int saved, required int perDay}) {
  if (perDay <= 0) return null;
  final need = price - saved;
  if (need <= 0) return 0;
  return (need + perDay - 1) ~/ perDay;
}
