import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/dates.dart';
import '../core/money.dart';
import '../core/money_rules.dart';
import '../data/database.dart';
import '../data/entry_repository.dart';
import '../data/secure_key.dart';

/// The nightly summary text, in the app language. Pure: easy to test.
(String, String) nightlySummaryText({required int spentToday, required int dailyLimit, required bool bangla}) {
  final left = leftToday(dailyLimit: dailyLimit, spentToday: spentToday);
  if (bangla) {
    final title = 'আজ খরচ ${formatTk(spentToday, bangla: true)}';
    final body = left >= 0
        ? 'আজকের সীমার ${formatTk(left, bangla: true)} বাকি ছিল। ভালো করেছেন!'
        : 'আজ সীমার চেয়ে ${formatTk(-left, bangla: true)} বেশি খরচ হয়েছে।';
    return (title, spentToday == 0 ? 'আজ কোনো খরচ নেই। দারুণ!' : body);
  }
  final title = 'Today you spent ${formatTk(spentToday)}';
  final body = left >= 0
      ? '${formatTk(left)} of your daily limit was left. You are fine.'
      : 'That is ${formatTk(-left)} more than your daily limit.';
  return (title, spentToday == 0 ? 'No spending today. Well done!' : body);
}

/// Runs at 10:00 PM in a background engine that SummaryWorker.kt starts.
@pragma('vm:entry-point')
Future<void> summaryWorkerMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  const channel = MethodChannel('takzo/background');
  AppDatabase? db;
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('nightlySummary') ?? false) {
      db = AppDatabase.encrypted(await getOrCreateDatabaseKey());
      final today = dayStart(DateTime.now());
      final entries = await EntryRepository(db).watchBetween(today, today.add(const Duration(days: 1))).first;
      final (title, body) = nightlySummaryText(
        spentToday: spentOf(entries),
        dailyLimit: prefs.getInt('dailyLimit') ?? 150000,
        bangla: prefs.getString('language') == 'bn',
      );
      await channel.invokeMethod('notify', {'title': title, 'body': body});
    }
  } catch (_) {
    // Nothing is logged: it could contain amounts.
  } finally {
    await db?.close();
    await channel.invokeMethod('done');
  }
}
