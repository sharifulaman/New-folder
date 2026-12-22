import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/voice/number_words.dart';
import 'package:takzo/voice/voice_parser.dart';

void main() {
  final now = DateTime.utc(2026, 8, 12, 14, 30);

  test('number words in Bangla and English', () {
    expect(wordsToDigits('আশি'), '80');
    expect(wordsToDigits('eighty'), '80');
    expect(wordsToDigits('দেড়শ'), '150');
    expect(wordsToDigits('আড়াইশ'), '250');
    expect(wordsToDigits('সাড়ে তিনশ'), '350');
    expect(wordsToDigits('দুই হাজার'), '2000');
    expect(wordsToDigits('দেড় হাজার'), '1500');
    expect(wordsToDigits('দুই হাজার পাঁচশ'), '2500');
    expect(wordsToDigits('two thousand five hundred and fifty'), '2550');
    expect(wordsToDigits('পঁচিশ হাজার'), '25000');
    expect(wordsToDigits('এক লাখ'), '100000');
    expect(wordsToDigits('৮০'), '80');
    expect(wordsToDigits('2 হাজার'), '2 হাজার'); // digits keep their unit for the quick parser
  });

  test('small number words are not money unless next to taka', () {
    expect(wordsToDigits('এক কাপ চা'), 'এক কাপ চা');
    expect(wordsToDigits('পাঁচ টাকা'), '5 টাকা');
  });

  test('two entries from one sentence (spec done-when)', () {
    final r = parseSpoken('রিকশা ৮০ টাকা, lunch 250 bKash', now).records;
    expect(r.length, 2);
    expect((r[0].amount, r[0].cat, r[0].acct, r[0].kind), (8000, 'transport', 'Cash', 'expense'));
    expect((r[1].amount, r[1].cat, r[1].acct, r[1].kind), (25000, 'food', 'bKash', 'expense'));
  });

  test('split without a comma, on "and", and with spoken numbers', () {
    var r = parseSpoken('rickshaw 80 lunch 250 bkash', now).records;
    expect(r.map((e) => (e.amount, e.cat, e.acct)), [(8000, 'transport', 'Cash'), (25000, 'food', 'bKash')]);
    r = parseSpoken('রিকশা আশি টাকা আর lunch দেড়শ টাকা', now).records;
    expect(r.map((e) => (e.amount, e.cat)), [(8000, 'transport'), (15000, 'food')]);
    r = parseSpoken('80 taka rickshaw 250 lunch', now).records;
    expect(r.map((e) => (e.amount, e.cat)), [(8000, 'transport'), (25000, 'food')]);
  });

  test('yesterday, income and a single entry', () {
    final y = parseSpoken('গতকাল বাজার ১,২০০', now).records.single;
    expect((y.amount, y.cat, y.d), (120000, 'groceries', '2026-08-11'));
    final s = parseSpoken('salary 45,000 received', now).records.single;
    expect((s.amount, s.kind, s.cat), (4500000, 'income', 'salary'));
    final w = parseSpoken('দুই হাজার টাকা বাজার', now).records.single;
    expect((w.amount, w.cat), (200000, 'groceries'));
  });

  test('nothing to read gives no entry', () {
    final r = parseSpoken('hello there', now);
    expect(r.records, isEmpty);
    expect(r.skipped, ['hello there']);
  });
}
