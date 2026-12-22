import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/sms/sms_parser.dart';

void main() {
  final fixtures = jsonDecode(File('test/fixtures/sms_fixtures.json').readAsStringSync()) as Map<String, dynamic>;
  // The fixtures were made with now = 2026-12-22 20:00 (Dhaka wall clock).
  final now = DateTime.utc(2026, 12, 22, 20, 0);

  group('every SMS fixture', () {
    for (final f in fixtures['sms'] as List) {
      final text = f['text'] as String;
      test('${f['sender']}: ${f['why']}', () {
        final res = parseSms(text, now, f['sender'] as String);
        final expected = Map<String, Object?>.from(f['expected'] as Map);
        if (expected.containsKey('skip')) {
          expect(res.skip?.name, expected['skip']);
        } else {
          expect(res.skip, isNull);
          expect(res.record!.toMap(), expected);
        }
      });
    }
  });

  group('every typed or spoken fixture', () {
    for (final f in fixtures['spokenOrTyped'] as List) {
      test(f['text'] as String, () {
        final res = parseQuick(f['text'] as String, now);
        final expected = Map<String, Object?>.from(f['expected'] as Map);
        if (expected.containsKey('skip')) {
          expect(res.skip?.name, expected['skip']);
        } else {
          expect(res.record!.toMap(), expected);
        }
      });
    }
  });

  group('same payment twice', () {
    SmsRecord sms(String text, String sender) => parseSms(text, now, sender).record!;
    test('same transaction id is one payment', () {
      final a = sms('You have received deposit from NRBC Bank of Tk 500.00. Fee Tk 0.00. Balance Tk 1,320.00. TrxID ABC1DEF2GH at 22/12/2026 13:20', 'bKash');
      final b = sms('You have received deposit from NRBC Bank of Tk 500.00. Fee Tk 0.00. Balance Tk 1,320.00. TrxID ABC1DEF2GH at 22/12/2026 13:20', 'bKash');
      expect(findTwin(b, [a]), isNotNull);
    });
    test('different transaction id is not a twin', () {
      final a = sms('You have received deposit from NRBC Bank of Tk 500.00. Fee Tk 0.00. Balance Tk 1,320.00. TrxID ABC1DEF2GH at 22/12/2026 13:20', 'bKash');
      final b = sms('You have received deposit from NRBC Bank of Tk 500.00. Fee Tk 0.00. Balance Tk 1,320.00. TrxID ZZZ9YYY8XX at 22/12/2026 13:20', 'bKash');
      expect(findTwin(b, [a]), isNull);
    });
    test('bank debit + wallet deposit of the same money is one transfer', () {
      final debit = SmsRecord(amount: 50000, d: '2026-12-22', t: '13:19', acct: 'NRBC Bank', kind: 'expense', note: 'Debited', chk: true);
      final wallet = sms('You have received deposit from NRBC Bank of Tk 500.00. Fee Tk 0.00. Balance Tk 1,320.00. TrxID ABC1DEF2GH at 22/12/2026 13:20', 'bKash');
      expect(findTwin(wallet, [debit]), isNotNull);
    });
    test('typed entry is never matched silently', () {
      final typed = SmsRecord(amount: 64000, src: 'typed', d: '2026-12-22', t: '18:42', acct: 'Prime Bank', kind: 'expense', note: 'SHWAPNO');
      final s = sms('You have transacted BDT 640.00 at SHWAPNO using Card# *8890 on 22-12-2026 06:42 PM', 'PRIME BANK');
      expect(findTwin(s, [typed]), isNull);
    });
  });

  test('OTP leaves nothing behind', () {
    for (final t in ['Your OTP is 123456', 'Use verification code 998877 for bKash', 'one time password 5566']) {
      expect(parseSms(t, now, 'bKash').skip, SmsSkip.otp);
    }
  });
}
