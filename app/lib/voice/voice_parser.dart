import '../core/dates.dart';
import '../sms/sms_parser.dart';
import 'number_words.dart';

/// "রিকশা ৮০ টাকা, lunch 250 bKash" -> two entries. Pure code, no Flutter.
/// Reuses [parseQuick], so categories, accounts and dates use the same word lists as SMS.

/// Words that stay with the amount before them: "80 taka", "250 bKash", "120 from bKash".
bool _staysWithAmount(String w) =>
    RegExp(r'^(taka|tk|bdt|৳|টাকা|টাকার|from|by|with|via|using|cash|থেকে|দিয়ে|নগদে|বিকাশে|rocket|nagad|bkash|upay)\.?$',
            caseSensitive: false)
        .hasMatch(w) ||
    banksIn(w).isNotEmpty;

bool _isAmount(String w) => RegExp(r'^\d').hasMatch(w);

/// Splits one sentence piece into one piece per amount.
List<List<String>> _splitByAmount(List<String> tokens) {
  final amountAt = [for (var i = 0; i < tokens.length; i++) if (_isAmount(tokens[i])) i];
  if (amountAt.length <= 1) return [tokens];

  // The unit after an amount ("2 hajar", "5 k") is part of the amount.
  bool isUnit(String w) => RegExp(r'^(k|hajar|hazar|thousand|হাজার|lakh|lac|লাখ)$', caseSensitive: false).hasMatch(w);

  final amountFirst = amountAt.first == 0; // "80 taka rickshaw 250 lunch"
  final parts = <List<String>>[];
  var start = 0;
  for (var a = 0; a < amountAt.length - 1; a++) {
    int cut;
    if (amountFirst) {
      cut = amountAt[a + 1];
    } else {
      cut = amountAt[a] + 1;
      if (cut < tokens.length && isUnit(tokens[cut])) cut++;
      while (cut < amountAt[a + 1] && _staysWithAmount(tokens[cut])) {
        cut++;
      }
    }
    parts.add(tokens.sublist(start, cut));
    start = cut;
  }
  parts.add(tokens.sublist(start));
  return parts;
}

/// Splits what was heard into one text per expense.
List<String> splitSpoken(String heard) {
  final text = wordsToDigits(heard);
  // Hard breaks: commas, the Bangla full stop, "and", "আর", "এবং", "&".
  final pieces = text.split(RegExp(r'\s*(?:(?<!\d),|,(?!\d)|[।;&])\s*|\s+(?:and|আর|এবং)\s+', caseSensitive: false));
  final out = <String>[];
  for (final piece in pieces) {
    final tokens = piece.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) continue;
    for (final part in _splitByAmount(tokens)) {
      out.add(part.join(' '));
    }
  }
  return out;
}

/// One entry per sentence piece that has an amount. [now] is Dhaka wall time, like for [parseQuick].
/// Pieces without an amount are returned in [skipped] so the screen can say it did not understand them.
class SpokenEntries {
  SpokenEntries(this.records, this.skipped);
  final List<SmsRecord> records;
  final List<String> skipped;
}

SpokenEntries parseSpoken(String heard, DateTime now) {
  final records = <SmsRecord>[];
  final skipped = <String>[];
  for (final piece in splitSpoken(heard)) {
    final res = parseQuick(piece, now);
    final r = res.record;
    if (r == null) {
      skipped.add(piece);
    } else {
      r.src = 'voice';
      records.add(r);
    }
  }
  return SpokenEntries(records, skipped);
}

/// The real time of a parsed entry (the record holds Dhaka date and time as text).
DateTime recordTime(SmsRecord r) {
  final d = r.d.split('-'), t = r.t.split(':');
  return fromDhaka(DateTime.utc(int.parse(d[0]), int.parse(d[1]), int.parse(d[2]), int.parse(t[0]), int.parse(t[1])));
}
