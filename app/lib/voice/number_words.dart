import '../core/money.dart';

/// Turns spoken numbers into digits: "আশি" -> 80, "দেড়শ" -> 150, "two thousand five hundred" -> 2500.
/// Pure code. Only whole words are changed; anything else in the sentence is left alone.

const _bnSmall = <String, int>{
  'এক': 1, 'দুই': 2, 'দু': 2, 'তিন': 3, 'চার': 4, 'পাঁচ': 5, 'পাচ': 5, 'ছয়': 6, 'সাত': 7, 'আট': 8,
  'দশ': 10, 'এগারো': 11, 'এগার': 11, 'বারো': 12, 'বার': 12, 'তেরো': 13, 'তের': 13, 'চৌদ্দ': 14, 'পনেরো': 15, 'পনের': 15,
  'ষোলো': 16, 'ষোল': 16, 'সতেরো': 17, 'সতের': 17, 'আঠারো': 18, 'আঠার': 18, 'উনিশ': 19, 'বিশ': 20,
  'একুশ': 21, 'বাইশ': 22, 'তেইশ': 23, 'চব্বিশ': 24, 'পঁচিশ': 25, 'পচিশ': 25, 'ছাব্বিশ': 26, 'সাতাশ': 27, 'আটাশ': 28,
  'ঊনত্রিশ': 29, 'উনত্রিশ': 29, 'ত্রিশ': 30, 'একত্রিশ': 31, 'বত্রিশ': 32, 'তেত্রিশ': 33, 'চৌত্রিশ': 34,
  'পঁয়ত্রিশ': 35, 'ছত্রিশ': 36, 'সাঁইত্রিশ': 37, 'আটত্রিশ': 38, 'ঊনচল্লিশ': 39, 'উনচল্লিশ': 39, 'চল্লিশ': 40,
  'একচল্লিশ': 41, 'বিয়াল্লিশ': 42, 'তেতাল্লিশ': 43, 'চুয়াল্লিশ': 44, 'পঁয়তাল্লিশ': 45, 'ছেচল্লিশ': 46, 'সাতচল্লিশ': 47,
  'আটচল্লিশ': 48, 'ঊনপঞ্চাশ': 49, 'উনপঞ্চাশ': 49, 'পঞ্চাশ': 50, 'একান্ন': 51, 'বায়ান্ন': 52, 'তিপ্পান্ন': 53,
  'চুয়ান্ন': 54, 'পঞ্চান্ন': 55, 'ছাপ্পান্ন': 56, 'সাতান্ন': 57, 'আটান্ন': 58, 'ঊনষাট': 59, 'উনষাট': 59, 'ষাট': 60,
  'একষট্টি': 61, 'বাষট্টি': 62, 'তেষট্টি': 63, 'চৌষট্টি': 64, 'পঁয়ষট্টি': 65, 'ছেষট্টি': 66, 'সাতষট্টি': 67,
  'আটষট্টি': 68, 'ঊনসত্তর': 69, 'উনসত্তর': 69, 'সত্তর': 70, 'একাত্তর': 71, 'বাহাত্তর': 72, 'তিয়াত্তর': 73,
  'চুয়াত্তর': 74, 'পঁচাত্তর': 75, 'পচাত্তর': 75, 'ছিয়াত্তর': 76, 'সাতাত্তর': 77, 'আটাত্তর': 78, 'ঊনআশি': 79,
  'উনআশি': 79, 'আশি': 80, 'একাশি': 81, 'বিরাশি': 82, 'তিরাশি': 83, 'চুরাশি': 84, 'পঁচাশি': 85, 'পচাশি': 85,
  'ছিয়াশি': 86, 'সাতাশি': 87, 'আটাশি': 88, 'ঊননব্বই': 89, 'উননব্বই': 89, 'নব্বই': 90, 'একানব্বই': 91,
  'বিরানব্বই': 92, 'তিরানব্বই': 93, 'চুরানব্বই': 94, 'পঁচানব্বই': 95, 'পচানব্বই': 95, 'ছিয়ানব্বই': 96,
  'সাতানব্বই': 97, 'আটানব্বই': 98, 'নিরানব্বই': 99,
};

const _enSmall = <String, int>{
  'zero': 0, 'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9,
  'ten': 10, 'eleven': 11, 'twelve': 12, 'thirteen': 13, 'fourteen': 14, 'fifteen': 15, 'sixteen': 16,
  'seventeen': 17, 'eighteen': 18, 'nineteen': 19, 'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50,
  'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
};

/// Words that are a whole number on their own and may be fractions: "দেড়" 1.5, "আড়াই" 2.5.
const _bnHalfNumbers = <String, double>{'দেড়': 1.5, 'দেড': 1.5, 'আড়াই': 2.5};

/// A hundred written as one word: "দুইশ", "পাঁচশো", "দেড়শ", "আড়াইশ".
double? _bnHundredWord(String w) {
  final m = RegExp(r'^(.+?)(শো|শ)$').firstMatch(w);
  if (m == null) return null;
  final base = m.group(1)!;
  final v = _bnHalfNumbers[base] ?? (base == 'নয়' ? 9.0 : _bnSmall[base]?.toDouble());
  if (v == null || v >= 10) return null;
  return v * 100;
}

const _bnThousand = {'হাজার', 'হাজারে'};
const _bnLakh = {'লাখ', 'লক্ষ', 'লাখে'};

enum _T { small, hundredWord, half, sade, hundred, thousand, lakh, and, other }

class _Tok {
  _Tok(this.text, this.type, [this.value = 0]);
  final String text;
  final _T type;
  final double value;
}

_Tok _classify(String w) {
  final l = w.toLowerCase();
  if (_bnSmall.containsKey(w)) return _Tok(w, _T.small, _bnSmall[w]!.toDouble());
  if (_enSmall.containsKey(l)) return _Tok(w, _T.small, _enSmall[l]!.toDouble());
  if (_bnHalfNumbers.containsKey(w)) return _Tok(w, _T.half, _bnHalfNumbers[w]!);
  if (w == 'সাড়ে') return _Tok(w, _T.sade);
  final h = _bnHundredWord(w);
  if (h != null) return _Tok(w, _T.hundredWord, h);
  if (l == 'hundred' || w == 'শ' || w == 'শো') return _Tok(w, _T.hundred);
  if (l == 'thousand' || _bnThousand.contains(w)) return _Tok(w, _T.thousand);
  if (l == 'lakh' || l == 'lac' || _bnLakh.contains(w)) return _Tok(w, _T.lakh);
  if (l == 'and' || w == 'আর') return _Tok(w, _T.and);
  return _Tok(w, _T.other);
}

bool _isMoneyWord(String w) => RegExp(r'^(taka|tk|bdt|৳|টাকা|টাকার)\.?$', caseSensitive: false).hasMatch(w);

/// Value of a run of number words, or null when it is not a number.
double? _evaluate(List<_Tok> run) {
  var total = 0.0, cur = 0.0;
  var sade = false;
  var any = false;
  for (final t in run) {
    switch (t.type) {
      case _T.small:
        cur += t.value + (sade ? 0.5 : 0);
        sade = false;
        any = true;
      case _T.half:
        cur += t.value;
        any = true;
      case _T.sade:
        sade = true;
      case _T.hundredWord:
        cur += t.value + (sade ? 50 : 0);
        sade = false;
        any = true;
      case _T.hundred:
        cur = (cur == 0 ? 1 : cur) * 100;
        any = true;
      case _T.thousand:
        total += (cur == 0 ? 1 : cur) * 1000;
        cur = 0;
        any = true;
      case _T.lakh:
        total += (cur == 0 ? 1 : cur) * 100000;
        cur = 0;
        any = true;
      default:
        break;
    }
  }
  return any ? total + cur : null;
}

/// Replaces spoken numbers with digits. Digits that are already there stay as they are.
String wordsToDigits(String input) {
  final text = toLatinDigits(input);
  // Words, digit groups ("1,200"), and the separators , and ।
  final raw = RegExp(r'\d[\d,]*\d(?:\.\d+)?|\d|[,।]|[^\s,।\d]+').allMatches(text).map((m) => m.group(0)!).toList();
  final out = <String>[];
  var i = 0;
  while (i < raw.length) {
    final first = _classify(raw[i]);
    if (first.type == _T.other || first.type == _T.and) {
      out.add(raw[i]);
      i++;
      continue;
    }
    // A run of number words. "and" only counts between two number words.
    final run = <_Tok>[];
    var j = i;
    while (j < raw.length) {
      final t = _classify(raw[j]);
      if (t.type == _T.other) break;
      if (t.type == _T.and) {
        if (run.isEmpty || j + 1 >= raw.length || _classify(raw[j + 1]).type == _T.other || _classify(raw[j + 1]).type == _T.and) break;
        j++;
        continue;
      }
      run.add(t);
      j++;
    }
    // A unit right after digits ("2 হাজার", "5 lakh") belongs to the digits: leave it for the quick parser.
    final afterDigits = out.isNotEmpty && RegExp(r'^\d').hasMatch(out.last);
    final onlyUnits = run.every((t) => t.type == _T.thousand || t.type == _T.lakh || t.type == _T.hundred);
    final v = (afterDigits && onlyUnits) ? null : _evaluate(run);
    if (v == null) {
      for (var k = i; k < j; k++) {
        out.add(raw[k]);
      }
      i = j == i ? i + 1 : j;
      continue;
    }
    // Small numbers like "এক কাপ চা" are words, not money. They count only next to "taka" or at the end.
    final next = j < raw.length ? raw[j] : null;
    final small = v < 10;
    if (small && !(next == null || _isMoneyWord(next) || next == ',' || next == '।')) {
      for (var k = i; k < j; k++) {
        out.add(raw[k]);
      }
      i = j;
      continue;
    }
    out.add(v == v.roundToDouble() ? v.round().toString() : v.toString());
    i = j;
  }
  return out.join(' ').replaceAll(' ,', ',').replaceAll(' ।', '।');
}
