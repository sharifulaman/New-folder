import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/app/router.dart';
import 'package:takzo/app/tokens.dart';
import 'package:takzo/core/words.dart';
import 'package:takzo/data/database.dart';
import 'package:takzo/data/providers.dart';
import 'package:takzo/platform/summary_worker.dart';
import 'package:takzo/update/update_info.dart';
import 'package:takzo/update/update_service.dart';

import 'phase3_test.dart' show settle;
import 'phase4_test.dart' show boot, finish;

const _sha = 'a3f1c2d4e5b6a7980112233445566778899aabbccddeeff00112233445566778';

UpdateInfo _info() => UpdateInfo.parse('''
{"version":"1.2.0","build":12,"sizeMb":18,"sha256":"$_sha","url":"https://example.com/takzo-1.2.0.apk",
 "news":{"en":["Full black mode","4 more app icons"],"bn":["পুরো কালো","আরও আইকন"]}}''');

class FakeUpdates extends UpdateService {
  FakeUpdates(this.next);
  final UpdateInfo? next;
  @override
  Future<UpdateInfo?> check() async => next;
  @override
  Future<String> currentVersion() async => '1.1.0';
}

void main() {
  group('version.json', () {
    test('reads a good file', () {
      final u = _info();
      expect((u.version, u.build, u.sizeMb), ('1.2.0', 12, 18));
      expect(u.isNewerThan(11), isTrue);
      expect(u.isNewerThan(12), isFalse);
      expect(u.news(true), ['পুরো কালো', 'আরও আইকন']);
      expect(u.news(false).first, 'Full black mode');
    });

    test('refuses http and a missing or short sha256', () {
      expect(() => UpdateInfo.parse('{"version":"1","build":2,"sha256":"$_sha","url":"http://x/a.apk"}'), throwsFormatException);
      expect(() => UpdateInfo.parse('{"version":"1","build":2,"sha256":"abc","url":"https://x/a.apk"}'), throwsFormatException);
      expect(() => UpdateInfo.parse('{"version":"1","build":2,"url":"https://x/a.apk"}'), throwsFormatException);
    });

    test('sha256 check finds a changed file', () {
      final bytes = 'hello'.codeUnits;
      const good = '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824';
      expect(sameSha256(bytes, good), isTrue);
      expect(sameSha256(bytes, good.toUpperCase()), isTrue);
      expect(sameSha256('hellO'.codeUnits, good), isFalse);
    });
  });

  test('nightly summary text, English and Bangla', () {
    expect(nightlySummaryText(spentToday: 100000, dailyLimit: 150000, bangla: false),
        ('Today you spent Tk 1,000', 'Tk 500 of your daily limit was left. You are fine.'));
    expect(nightlySummaryText(spentToday: 200000, dailyLimit: 150000, bangla: false).$2, 'That is Tk 500 more than your daily limit.');
    expect(nightlySummaryText(spentToday: 0, dailyLimit: 150000, bangla: false).$2, 'No spending today. Well done!');
    final (t, b) = nightlySummaryText(spentToday: 100000, dailyLimit: 150000, bangla: true);
    expect(t, contains('১,০০০'));
    expect(b, contains('বাকি'));
  });

  test('Bangla words and patterns', () {
    expect(toBangla('Settings'), 'সেটিংস');
    expect(toBangla('Daily limit'), 'দৈনিক সীমা');
    expect(toBangla('4 accounts connected'), '৪টি অ্যাকাউন্ট যুক্ত');
    expect(toBangla('Downloading 62%'), 'ডাউনলোড হচ্ছে ৬২%');
    expect(toBangla('Something with no Bangla yet'), 'Something with no Bangla yet');
  });

  testWidgets('Settings: limit buttons, update pill, Bangla switch', (tester) async {
    final db = AppDatabase.memory();
    await boot(tester, db, [updateServiceProvider.overrideWithValue(FakeUpdates(_info()))]);
    router.push('/settings');
    await settle(tester);

    expect(find.text('Tk 0'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Higher'));
    await settle(tester);
    expect(find.text('Tk 100'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Higher'));
    await settle(tester);
    expect(find.text('Tk 200'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Lower'));
    await settle(tester);
    expect(find.text('Tk 100'), findsOneWidget);

    await tester.tap(find.text('বাংলা'));
    await settle(tester);
    expect(find.text('দৈনিক সীমা'), findsOneWidget);
    expect(find.text('Daily limit'), findsNothing);
    await tester.scrollUntilVisible(find.text('রাতের সারাংশ'), 200);
    await tester.scrollUntilVisible(find.text('১.২.০ তৈরি'), 200);
    await finish(tester);
  });

  testWidgets('App update: new version shows news and Update now; no update shows up to date', (tester) async {
    final db = AppDatabase.memory();
    await boot(tester, db, [updateServiceProvider.overrideWithValue(FakeUpdates(_info()))]);
    router.push('/settings/update');
    await settle(tester);
    expect(find.text('Version 1.2.0 is ready'), findsOneWidget);
    expect(find.text('Full black mode'), findsOneWidget);
    expect(find.text('Update now · আপডেট করুন'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Your expenses stay safe in every update.'), 200);
    await finish(tester);

    final db2 = AppDatabase.memory();
    await boot(tester, db2, [updateServiceProvider.overrideWithValue(FakeUpdates(null))]);
    router.push('/settings/update');
    await settle(tester);
    expect(find.text('You are up to date'), findsOneWidget);
    expect(find.text('Check again'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('App colours: a ready theme changes the Today colour everywhere, and back', (tester) async {
    final db = AppDatabase.memory();
    await boot(tester, db, [updateServiceProvider.overrideWithValue(FakeUpdates(null))]);
    final before = Section.today.main;
    router.push('/settings/colours');
    await settle(tester);
    await tester.tap(find.text('Ocean'));
    await settle(tester);
    await tester.tap(find.text('Save my theme · সেভ করুন'));
    await settle(tester);
    expect(Section.today.main, isNot(before));
    final c = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
    expect(c.read(settingsStateProvider).themeColours, isNotEmpty);

    await tester.tap(find.text('Colourful'));
    await settle(tester);
    await tester.tap(find.text('Save my theme · সেভ করুন'));
    await settle(tester);
    expect(Section.today.main, before);
    await finish(tester);
  });
}
