import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../data/banks.dart';
import '../data/database.dart';
import '../data/secure_key.dart';
import 'sms_platform.dart';
import 'sms_processor.dart';

/// Runs in a background engine that Kotlin starts when a bank SMS arrives and the app is closed.
/// Opens the encrypted database, saves the queued messages, and tells Kotlin it is done.
@pragma('vm:entry-point')
Future<void> smsWorkerMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  const done = MethodChannel('takzo/sms_worker');
  AppDatabase? db;
  try {
    final platform = SmsPlatform();
    final items = await platform.takeQueue();
    if (items.isNotEmpty) {
      db = AppDatabase.encrypted(await getOrCreateDatabaseKey());
      await SmsProcessor(db, await loadBanks()).processAll(items);
      await platform.ack([for (final i in items) if (i.id != null) i.id!]);
    }
  } catch (_) {
    // Nothing is logged: it could contain message text. Unacked messages are tried again.
  } finally {
    await db?.close();
    await done.invokeMethod('done');
  }
}
