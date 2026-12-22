import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:takzo/app/app.dart';
import 'package:takzo/data/database.dart';
import 'package:takzo/data/providers.dart';
import 'package:takzo/data/settings.dart';

/// Database and asset loading need real time, so wait outside the fake clock.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  testWidgets('Phase 1 done-when: Rickshaw 80 in three taps shows on Today', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'onboarded': true, 'seenIntro': true});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase.memory();

    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        settingsProvider.overrideWithValue(AppSettings(prefs)),
      ],
      child: const TakzoApp(),
    ));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 2)); // loading page
    await settle(tester);
    expect(find.text('No spending yet today'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Add entry'));
    await settle(tester);
    await tester.tap(find.text('8'));
    await tester.tap(find.text('0'));
    await tester.pump();
    await tester.tap(find.text('Transport'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('Transport'), findsOneWidget); // entry title on Today
    expect(find.text('80'), findsWidgets);
    expect(find.text('No spending yet today'), findsNothing);

    // Dispose the tree so the clock timer stops. The in-memory database just goes away.
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
  });
}
