import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takzo/app/app.dart';
import 'package:takzo/app/router.dart';
import 'package:takzo/core/report_doc.dart';
import 'package:takzo/core/report_math.dart';
import 'package:takzo/data/card_repository.dart';
import 'package:takzo/data/database.dart';
import 'package:takzo/data/providers.dart';
import 'package:takzo/data/settings.dart';
import 'package:takzo/pdf/pdf_export.dart';
import 'package:takzo/vault/card_secrets.dart';
import 'package:takzo/vault/platform_guards.dart';
import 'package:takzo/vault/vault_passcode.dart';
import 'package:takzo/voice/speech_input.dart';
import 'package:takzo/widgets/widgets.dart';

import 'phase3_test.dart' show at, seed, settle;

class FakeSpeech implements SpeechInput {
  FakeSpeech(this.says);
  final String says;
  @override
  Future<bool> start({required bool bangla, required void Function(String, bool) onText, required void Function(double) onLevel, required void Function(String) onError}) async {
    onText(says, true);
    return true;
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

class FakeAuth implements DeviceAuth {
  FakeAuth({this.ok = true, this.available = true, this.finger = false});
  bool ok, available, finger;
  int asked = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<bool> hasFingerprint() async => finger;
  @override
  Future<bool> authenticate(String reason, {bool fingerprintOnly = false}) async {
    asked++;
    return ok;
  }
}

Future<void> typeCode(WidgetTester tester, String code) async {
  for (final d in code.split('')) {
    await tester.tap(find.text(d).last);
    await tester.pump();
  }
  await settle(tester);
}

class FakeGuards implements ScreenSecurity, SensitiveClipboard {
  bool secure = false;
  String? copied;
  @override
  Future<void> setSecure(bool on) async => secure = on;
  @override
  Future<void> copy(String text, {Duration clearAfter = const Duration(seconds: 30)}) async => copied = text;
}

class MemorySecrets implements CardSecrets {
  final map = <String, String>{};
  @override
  Future<void> write(String ref, String number) async => map[ref] = number;
  @override
  Future<String?> read(String ref) async => map[ref];
  @override
  Future<void> delete(String ref) async => map.remove(ref);
}

Future<void> boot(WidgetTester tester, AppDatabase db, List<Override> extra) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'onboarded': true, 'seenIntro': true, 'voiceNoticeSeen': true, 'userName': 'Shabbir Ashab'});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      settingsProvider.overrideWithValue(AppSettings(prefs)),
      nowProvider.overrideWithValue(at(22, 20)),
      ...extra,
    ],
    child: const TakzoApp(),
  ));
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
  await tester.pump(const Duration(seconds: 2));
  await settle(tester);
}

Future<void> finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('Voice: "রিকশা ৮০ টাকা, lunch 250 bKash" gives two correct entries', (tester) async {
    final db = AppDatabase.memory();
    await boot(tester, db, [speechInputProvider.overrideWithValue(FakeSpeech('রিকশা ৮০ টাকা, lunch 250 bKash'))]);

    router.go('/voice');
    await settle(tester);
    expect(find.text('I heard 2 entries'), findsOneWidget);
    expect(find.text('Nothing is saved yet.'), findsNothing); // hint line is longer
    expect(find.text('80'), findsOneWidget);
    expect(find.text('250'), findsOneWidget);
    expect(find.text('Save both'), findsOneWidget);
    // Nothing saved before the button.
    expect(await tester.runAsync(() => db.select(db.entries).get()), isEmpty);

    await tester.tap(find.text('Save both'));
    await settle(tester);
    final rows = (await tester.runAsync(() => db.select(db.entries).get()))!..sort((a, b) => a.amount.compareTo(b.amount));
    expect(rows.length, 2);
    expect((rows[0].amount, rows[0].category, rows[0].kind, rows[0].source), (8000, 'transport', EntryKind.expense, EntrySource.voice));
    expect((rows[1].amount, rows[1].category, rows[1].source), (25000, 'food', EntrySource.voice));
    // 80 on Cash, 250 on bKash (added because it was new).
    final accounts = {for (final a in (await tester.runAsync(() => db.select(db.accounts).get()))!) a.id: a};
    expect(accounts[rows[0].accountId]!.kind, AccountKind.cash);
    expect(accounts[rows[1].accountId]!.bankId, 'bkash');
    await finish(tester);
  });

  testWidgets('Vault: passcode every time, shows only last 4, copies safely, closes after 30 seconds', (tester) async {
    final db = AppDatabase.memory();
    final secrets = MemorySecrets();
    final guards = FakeGuards();
    final auth = FakeAuth();
    final repo = CardRepository(db, secrets);
    await tester.runAsync(() => repo.add(const CardInput(
        bankId: 'prime-bank', type: 'credit', network: 'Visa', number: '4111 1111 1111 8890', nameOnCard: 'Shabbir Ashab', expiry: '09/29', billDay: 5, payDay: 20, helpline: '16218')));
    await boot(tester, db, [
      cardSecretsProvider.overrideWithValue(secrets),
      deviceAuthProvider.overrideWithValue(auth),
      screenSecurityProvider.overrideWithValue(guards),
      sensitiveClipboardProvider.overrideWithValue(guards),
    ]);

    router.go('/vault');
    await settle(tester);
    expect(guards.secure, isTrue); // no screenshots
    // First time: make a passcode, twice.
    expect(find.text('Make a 4-digit passcode'), findsOneWidget);
    await typeCode(tester, '1234');
    expect(find.text('Type it again'), findsOneWidget);
    await typeCode(tester, '1234');
    expect(auth.asked, 0); // fingerprint is off by default
    expect(find.text('My cards'), findsOneWidget);
    // Only a hash is kept.
    expect(secrets.map.values.contains('1234'), isFalse);
    expect(find.text('•••• •••• •••• 8890'), findsOneWidget);
    expect(find.text('4111 1111 1111 8890'), findsNothing);
    expect(find.text('5th'), findsOneWidget);
    expect(find.text('20th'), findsOneWidget);
    expect(find.text('16218'), findsOneWidget);
    expect(find.text('CVV, PIN and OTP are never kept here.'), findsOneWidget);

    // The database never holds the full number.
    final row = (await tester.runAsync(() => db.select(db.cards).getSingle()))!;
    expect(row.last4, '8890');
    expect('${row.secretRef}${row.nameOnCard}${row.expiry}${row.helpline}'.contains('4111'), isFalse);

    await tester.tap(find.text('Show number'));
    await settle(tester);
    expect(find.text('4111 1111 1111 8890'), findsOneWidget);
    await tester.tap(find.text('Hide number'));
    await settle(tester);

    await tester.tap(find.text('Copy number'));
    await settle(tester);
    expect(guards.copied, '4111111111118890');

    // 30 seconds later it closes itself.
    await tester.pump(const Duration(seconds: 31));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Type your vault passcode'), findsOneWidget);
    expect(find.text('•••• •••• •••• 8890'), findsNothing);
    expect(find.byIcon(Icons.fingerprint), findsNothing);

    // Wrong passcode stays closed; right one opens.
    await typeCode(tester, '9999');
    expect(find.text('Wrong passcode. Please try again.'), findsOneWidget);
    await typeCode(tester, '1234');
    expect(find.text('My cards'), findsOneWidget);

    // Going to the background closes it too.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Type your vault passcode'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('Vault: 5 wrong passcodes make it wait; fingerprint opens when switched on', (tester) async {
    final db = AppDatabase.memory();
    final secrets = MemorySecrets();
    final auth = FakeAuth(finger: true, ok: false);
    await tester.runAsync(() async {
      final p = VaultPasscode(secrets);
      await p.set('2468');
      await p.setFingerprintOn(true);
    });
    await boot(tester, db, [
      cardSecretsProvider.overrideWithValue(secrets),
      deviceAuthProvider.overrideWithValue(auth),
      screenSecurityProvider.overrideWithValue(FakeGuards()),
    ]);
    router.go('/vault');
    await settle(tester);
    expect(auth.asked, 1); // asked for the finger at once
    expect(find.text('Type your vault passcode'), findsOneWidget);
    expect(find.byIcon(Icons.fingerprint), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await typeCode(tester, '0000');
    }
    expect(find.textContaining('Too many wrong tries'), findsOneWidget);
    await typeCode(tester, '2468'); // right, but must wait
    expect(find.text('My cards'), findsNothing);

    auth.ok = true;
    await tester.tap(find.byIcon(Icons.fingerprint));
    await settle(tester);
    expect(find.text('My cards'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('Settings: fingerprint switch only when the phone has a fingerprint', (tester) async {
    final db = AppDatabase.memory();
    final secrets = MemorySecrets();
    final auth = FakeAuth(finger: false);
    await boot(tester, db, [cardSecretsProvider.overrideWithValue(secrets), deviceAuthProvider.overrideWithValue(auth)]);
    router.go('/settings');
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Make a passcode'), 200);
    expect(find.text('Open with fingerprint'), findsNothing);
    await finish(tester);
  });

  testWidgets('PDF page: weekly preview, every-expense adds a page', (tester) async {
    final db = AppDatabase.memory();
    await tester.runAsync(() => seed(db));
    await boot(tester, db, []);
    router.go('/pdf');
    await settle(tester);
    expect(find.text('Weekly summary'), findsWidgets);
    expect(find.text('Tk 9,010'), findsWidgets);
    expect(find.widgetWithText(HeroPill, 'Page 1 of 1'), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await settle(tester);
    expect(find.widgetWithText(HeroPill, 'Page 1 of 2'), findsOneWidget);
    await finish(tester);
  });

  test('Report document: numbers, bank names only, page count', () async {
    final db = AppDatabase.memory();
    await seed(db);
    final all = await db.select(db.entries).get();
    final r = buildReport(all, ReportPeriod.week, at(22, 20));
    final doc = buildReportDoc(
        report: r, all: all, userName: 'Shabbir Ashab', bangla: false, includeAll: true, accountName: (_) => 'BRAC Bank ··2201');
    expect(doc.total, 'Tk 9,010');
    expect(doc.stats.map((s) => s.label), ['Spent', 'Each day', 'Highest day']);
    expect(doc.stats[2].value, 'Tk 2,100');
    expect(doc.rows.length, 7);
    expect(doc.rows.every((x) => x.account == 'BRAC Bank'), isTrue); // no digits of the account
    expect(doc.pageCount, 2);
    final bn = buildReportDoc(report: r, all: all, userName: '', bangla: true, includeAll: false, accountName: (_) => '');
    expect(bn.total, '৳ ৯,০১০');
    expect(bn.pageLabel(0), 'পৃষ্ঠা ১ / ১');
  });

  testWidgets('PDF file: pages become a real PDF (Bangla check picture saved)', (tester) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Load the real font, so the picture shows what the phone shows.
    final loader = FontLoader('AnekBangla');
    for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/AnekBangla-$f.ttf'));
    }
    await tester.runAsync(loader.load);

    final db = AppDatabase.memory();
    await tester.runAsync(() => seed(db));
    final all = (await tester.runAsync(() => db.select(db.entries).get()))!;
    final doc = buildReportDoc(
        report: buildReport(all, ReportPeriod.week, at(22, 20)),
        all: all, userName: 'শাব্বির আশহাব', bangla: true, includeAll: true, accountName: (_) => 'ব্র্যাক ব্যাংক');
    final keys = [for (var i = 0; i < doc.pageCount; i++) GlobalKey()];
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(child: Column(children: [for (var i = 0; i < doc.pageCount; i++) RepaintBoundary(key: keys[i], child: ReportPaper(doc: doc, page: i))])),
    ));
    final pngs = (await tester.runAsync(() => capturePages(keys, pixelRatio: 1.5)))!;
    expect(pngs.length, 2);
    final pdf = (await tester.runAsync(() => pdfFromPngs(pngs)))!;
    expect(String.fromCharCodes(pdf.sublist(0, 5)), '%PDF-');
    final dir = Directory(const String.fromEnvironment('PDF_OUT', defaultValue: 'build/pdf_check'))..createSync(recursive: true);
    File('${dir.path}/bangla_page1.png').writeAsBytesSync(Uint8List.fromList(pngs[0]));
    File('${dir.path}/report.pdf').writeAsBytesSync(pdf);
  });
}
