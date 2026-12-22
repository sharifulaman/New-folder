import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/core/masking.dart';
import 'package:takzo/data/database.dart';
import 'package:takzo/features/check/check_answers.dart';

Entry entry({EntryKind kind = EntryKind.expense, int amount = 70000, String title = 'To 017•• ••11', String category = 'other', bool check = true}) =>
    Entry(
      id: 1, kind: kind, amount: amount, fee: 0, accountId: 1, category: category, title: title,
      happenedAt: DateTime.utc(2026, 12, 22), source: EntrySource.sms, needsCheck: check, createdAt: DateTime.utc(2026, 12, 22),
    );

void main() {
  test('question type from the entry', () {
    expect(checkTypeOf(entry()), CheckType.sentMoney);
    expect(checkTypeOf(entry(kind: EntryKind.income, title: 'Received')), CheckType.receivedMoney);
    expect(checkTypeOf(entry(kind: EntryKind.income, category: 'refund')), CheckType.refund);
    expect(checkTypeOf(entry(kind: EntryKind.transfer, title: 'Credit card bill')), CheckType.cardBill);
    expect(checkTypeOf(entry(amount: 0)), CheckType.unread);
    expect(checkTypeOf(entry(title: 'Debited')), CheckType.other);
  });

  test('Family answer makes it a family expense and clears the check', () {
    final a = answersFor(CheckType.sentMoney).firstWhere((x) => x.label == 'Family');
    final e = applyAnswer(entry(), a);
    expect((e.kind, e.category, e.needsCheck), (EntryKind.expense, 'family', false));
  });

  test('My own account makes it a transfer, so it is not spending', () {
    final a = answersFor(CheckType.sentMoney).firstWhere((x) => x.label == 'My own account');
    expect(applyAnswer(entry(), a).kind, EntryKind.transfer);
  });

  test('money in answers: Salary, Paid back, Gift, My own account', () {
    expect(answersFor(CheckType.receivedMoney).map((a) => a.label), ['Salary', 'Paid back to me', 'Gift', 'My own account']);
  });

  test('numbers are masked: phone 017•• ••11, long numbers keep 4 digits', () {
    expect(maskNumbers('To 01712345611'), 'To 017•• ••11');
    expect(maskNumbers('card 4111111111111111'), 'card •••• 1111');
    expect(maskNumbers('Balance Tk 1,320.00'), 'Balance Tk 1,320.00');
    expect(ruleKey('To 01712345611'), 'to 017•• ••11');
  });
}
