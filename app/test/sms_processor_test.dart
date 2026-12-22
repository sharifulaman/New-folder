import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/core/money_rules.dart';
import 'package:takzo/data/banks.dart';
import 'package:takzo/data/database.dart';
import 'package:takzo/data/rule_repository.dart';
import 'package:takzo/sms/sms_gate.dart';
import 'package:takzo/sms/sms_processor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late List<Bank> banks;
  late SmsProcessor proc;

  // 22 Dec 2026, 20:00 in Dhaka = 14:00 UTC.
  final at = DateTime.utc(2026, 12, 22, 14, 0);
  RawSms sms(String sender, String body, [DateTime? when]) => RawSms(sender: sender, body: body, at: when ?? at);

  const bkashDeposit = 'You have received deposit from NRBC Bank of Tk 500.00. Fee Tk 0.00. Balance Tk 1,320.00. TrxID ABC1DEF2GH at 22/12/2026 13:20';
  const atm = 'Tk 2,000.00 withdrawn from A/C **2201 from GULSHAN ATM on 21-12-2026 05:10 PM. Balance Tk 18,400.00';
  const shwapno = 'You have transacted BDT 640.00 at SHWAPNO using Card# *8890 on 22-12-2026 06:42 PM';
  const sendMoney = 'Send Money Tk 700.00 to 01712345611 successful. Fee Tk 5.00. Balance Tk 365.00. TrxID QWE1RTY2UI at 21/12/2026 20:15';

  setUp(() async {
    db = AppDatabase.memory();
    banks = await loadBanks();
    proc = SmsProcessor(db, banks);
  });
  tearDown(() => db.close());

  Future<List<Entry>> entries() => db.select(db.entries).get();

  test('every bank name the parser knows is in banks.json (or reported here)', () {
    final missing = ['bKash', 'Nagad', 'Rocket', 'Upay', 'Pathao Pay', 'BRAC Bank', 'Prime Bank', 'NRBC Bank', 'City Bank', 'Eastern Bank', 'Dutch-Bangla Bank', 'Islami Bank', 'Al-Arafah Islami Bank', 'Mutual Trust Bank', 'Standard Chartered', 'Sonali Bank']
        .where((n) => matchBank(n, banks) == null);
    expect(missing, isEmpty);
  });

  test('OTP leaves no trace: no entry, no hash, no account', () async {
    final r = await proc.processAll([sms('bKash', 'Your bKash OTP is 123456. Do not share. Tk 500')]);
    expect(r.ignored, 1);
    expect(await entries(), isEmpty);
    expect(await db.select(db.smsSeen).get(), isEmpty);
    expect(await db.select(db.accounts).get(), hasLength(1)); // only Cash
  });

  test('a message that is not from a bank is skipped and never stored', () async {
    final r = await proc.processAll([sms('Rahim', 'bhai ami tomake Tk 500 pathabo kal')]);
    expect(r.ignored, 1);
    expect(await entries(), isEmpty);
    expect(await db.select(db.smsSeen).get(), isEmpty);
  });

  test('bank to wallet is a transfer, not spending, and sets the wallet balance', () async {
    await proc.processAll([sms('bKash', bkashDeposit)]);
    final e = (await entries()).single;
    expect(e.kind, EntryKind.transfer);
    expect(spentOf([e]), 0);
    expect(e.trxId, 'ABC1DEF2GH');
    final wallets = (await db.select(db.accounts).get()).where((a) => a.bankId == 'bkash').single;
    expect(wallets.balance, 132000);
  });

  test('ATM withdrawal does not count as spending', () async {
    await proc.processAll([sms('BRAC-BANK', atm)]);
    final e = (await entries()).single;
    expect(e.kind, EntryKind.transfer);
    expect(spentOf([e]), 0);
    final cash = (await db.select(db.accounts).get()).firstWhere((a) => a.kind == AccountKind.cash);
    expect(e.toAccountId, cash.id);
  });

  test('card purchase is spending in Groceries, with the card digits on the account', () async {
    await proc.processAll([sms('PRIME BANK', shwapno)]);
    final e = (await entries()).single;
    expect(e.kind, EntryKind.expense);
    expect(e.category, 'groceries');
    expect(e.amount, 64000);
    expect(e.needsCheck, isFalse);
    final acc = (await db.select(db.accounts).get()).firstWhere((a) => a.id == e.accountId);
    expect(acc.bankId, 'prime-bank');
    expect(acc.last4, '8890');
  });

  test('the same SMS twice gives one entry', () async {
    final r = await proc.processAll([sms('PRIME BANK', shwapno), sms('PRIME BANK', shwapno)]);
    expect(await entries(), hasLength(1));
    expect(r.duplicates, 1);
  });

  test('the same payment from a slightly different SMS time is still one entry', () async {
    await proc.processAll([sms('PRIME BANK', shwapno), sms('PRIME BANK', shwapno, at.add(const Duration(seconds: 3)))]);
    expect(await entries(), hasLength(1));
  });

  test('bank debit and the wallet deposit become one transfer', () async {
    await proc.processAll([
      sms('NRBC', 'Tk 500.00 debited from A/C **1122 on 22-12-2026 01:19 PM. Balance Tk 9,000.00'),
      sms('bKash', bkashDeposit),
    ]);
    final list = await entries();
    expect(list, hasLength(1));
    expect(list.single.kind, EntryKind.transfer);
    expect(list.single.needsCheck, isFalse);
  });

  test('send money asks, and the money counts as spent until answered', () async {
    await proc.processAll([sms('bKash', sendMoney)]);
    final e = (await entries()).single;
    expect(e.needsCheck, isTrue);
    expect(e.title, 'To 017•• ••11');
    expect(e.fee, 500);
    expect(e.rawText, isNot(contains('01712345611')));
  });

  test('a remembered answer is used next time for the same person', () async {
    final rules = RuleRepository(db);
    await rules.remember('to 017•• ••11', 'family', EntryKind.expense);
    await proc.processAll([sms('bKash', sendMoney)]);
    final e = (await entries()).single;
    expect(e.needsCheck, isFalse);
    expect(e.category, 'family');
    expect((await rules.find('to 017•• ••11'))!.timesUsed, 2);
  });

  test('a remembered "my own account" makes the next one a transfer', () async {
    await RuleRepository(db).remember('to 017•• ••11', 'other', EntryKind.transfer);
    await proc.processAll([sms('bKash', sendMoney)]);
    expect((await entries()).single.kind, EntryKind.transfer);
  });

  test('foreign currency is kept on Please check, not lost', () async {
    await proc.processAll([sms('EBL', 'Your card was used for USD 12.00 at AMAZON. Tk 1,440.00 will be billed. Card# *4455')]);
    final e = (await entries()).single;
    expect(e.needsCheck, isTrue);
    expect(e.amount, 0);
  });

  test('an unreadable bank message waits on Please check', () async {
    await proc.processAll([sms('BRAC-BANK', 'Dear customer, your a/c statement balance is available. Helpline 16221')]);
    final e = (await entries()).single;
    expect(e.needsCheck, isTrue);
    expect(e.amount, 0);
    expect(e.rawText, isNotNull);
  });

  test('the gate knows banks by sender, hint number or name', () {
    expect(isBankMessage('bKash', 'x', banks), isTrue);
    expect(isBankMessage('16218', 'x', banks), isTrue);
    expect(isBankMessage('BRAC-BANK', 'x', banks), isTrue);
    expect(isBankMessage('Mom', 'send Tk 500 please', banks), isFalse);
    expect(gateTokens(banks), containsAll(['bkash', 'brac bank']));
  });
}
