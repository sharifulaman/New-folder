import '../../data/database.dart';

/// What kind of question an entry needs. Pure code, easy to test.
enum CheckType { sentMoney, receivedMoney, refund, cardBill, unread, other }

CheckType checkTypeOf(Entry e) {
  if (e.amount == 0) return CheckType.unread;
  if (e.kind == EntryKind.income && e.category == 'refund') return CheckType.refund;
  if (e.kind == EntryKind.income) return CheckType.receivedMoney;
  if (e.kind == EntryKind.transfer) return CheckType.cardBill;
  if (e.title.startsWith('To ')) return CheckType.sentMoney;
  return CheckType.other;
}

/// One quick answer. [remember] = use it again for the same person or shop.
class CheckAnswer {
  const CheckAnswer(this.label, this.kind, this.category, {this.title, this.remember = true});
  final String label;
  final EntryKind kind;
  final String category;

  /// New title, or null to keep the old one.
  final String? title;
  final bool remember;
}

const _own = CheckAnswer('My own account', EntryKind.transfer, 'other');

List<CheckAnswer> answersFor(CheckType t) => switch (t) {
      CheckType.sentMoney => const [
          CheckAnswer('Family', EntryKind.expense, 'family'),
          CheckAnswer('Shopping', EntryKind.expense, 'shopping'),
          CheckAnswer('I lent it', EntryKind.expense, 'other', title: 'Lent money'),
          _own,
        ],
      CheckType.receivedMoney => const [
          CheckAnswer('Salary', EntryKind.income, 'salary', title: 'Salary'),
          CheckAnswer('Paid back to me', EntryKind.income, 'received', title: 'Paid back'),
          CheckAnswer('Gift', EntryKind.income, 'family', title: 'Gift'),
          _own,
        ],
      CheckType.refund => const [
          CheckAnswer('Yes, a refund', EntryKind.income, 'refund', remember: false),
          _own,
        ],
      CheckType.cardBill => const [
          CheckAnswer('Card bill, my own money', EntryKind.transfer, 'other', remember: false),
          CheckAnswer('No, I spent it', EntryKind.expense, 'other', remember: false),
        ],
      CheckType.other => const [
          CheckAnswer('Food', EntryKind.expense, 'food'),
          CheckAnswer('Groceries', EntryKind.expense, 'groceries'),
          CheckAnswer('Transport', EntryKind.expense, 'transport'),
          CheckAnswer('Bills', EntryKind.expense, 'bills'),
          CheckAnswer('Shopping', EntryKind.expense, 'shopping'),
          CheckAnswer('Health', EntryKind.expense, 'health'),
          CheckAnswer('Family', EntryKind.expense, 'family'),
          CheckAnswer('Other', EntryKind.expense, 'other'),
          _own,
        ],
      CheckType.unread => const [],
    };

/// The entry after the user tapped [a].
Entry applyAnswer(Entry e, CheckAnswer a) => e.copyWith(
      kind: a.kind,
      category: a.category,
      title: a.title ?? e.title,
      needsCheck: false,
    );
