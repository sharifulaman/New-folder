import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/core/money.dart';
import 'package:takzo/core/money_rules.dart';
import 'package:takzo/widgets/num_pad.dart';

void main() {
  group('money format', () {
    test('Indian grouping', () {
      expect(formatTk(12050000), 'Tk 1,20,500');
      expect(formatNumber(8000), '80');
      expect(formatNumber(100000000), '10,00,000');
      expect(formatNumber(12345), '123.45');
    });
    test('Bangla digits', () => expect(formatTk(12050000, bangla: true), '৳১,২০,৫০০'));
    test('parse', () {
      expect(parsePaisa('1,250.5'), 125050);
      expect(parsePaisa('৮০'), 8000);
      expect(parsePaisa(''), 0);
      expect(parsePaisa('.'), 0);
    });
  });

  group('section 9 rules with the sample data', () {
    test('saving a day and days for the phone goal', () {
      const income = 4500000, spent = 2846000; // Tk 45,000 in, Tk 28,460 out
      final saved = income - spent; // Tk 16,540
      final perDay = savingPerDay(savedThisMonth: saved, daysPassed: 22);
      expect(perDay, 75000); // Tk 750
      expect(daysForGoal(price: 6000000, saved: 1500000, perDay: perDay), 60);
    });
    test('not saving yet gives no date', () {
      expect(savingPerDay(savedThisMonth: -5, daysPassed: 10), 0);
      expect(daysForGoal(price: 1000, saved: 0, perDay: 0), isNull);
    });
  });

  group('today status', () {
    test('green, yellow, red', () {
      expect(limitStatus(dailyLimit: 150000, spentToday: 0), LimitStatus.fine);
      expect(limitStatus(dailyLimit: 150000, spentToday: 107000), LimitStatus.careful); // 430 left
      expect(limitStatus(dailyLimit: 150000, spentToday: 150001), LimitStatus.over);
    });
    test('exactly 30% left is yellow', () {
      expect(limitStatus(dailyLimit: 100000, spentToday: 70000), LimitStatus.careful);
    });
    test('wallet: a note per Tk 200, coins for the rest', () {
      final w = walletContents(43000); // Tk 430
      expect(w.notes, 2);
      expect(w.coins, 2); // Tk 30 left over -> about 2 coins
      expect(walletContents(-1).notes, 0);
      expect(walletContents(100000000).notes, 7);
    });
  });

  group('number pad', () {
    test('typing rules', () {
      expect(applyNumKey('', '8'), '8');
      expect(applyNumKey('8', '0'), '80');
      expect(applyNumKey('0', '0'), '0');
      expect(applyNumKey('0', '5'), '5');
      expect(applyNumKey('', '.'), '0.');
      expect(applyNumKey('1.5', '.'), '1.5');
      expect(applyNumKey('1.25', '9'), '1.25');
      expect(applyNumKey('80', '⌫'), '8');
    });
  });
}
