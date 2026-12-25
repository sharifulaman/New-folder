import 'package:flutter/services.dart';

import '../data/database.dart';
import '../data/secure_key.dart';
import 'drive_backup.dart';

@pragma('vm:entry-point')
Future<void> driveBackupWorkerMain() async {
  const channel = MethodChannel('takzo/background');
  try {
    final db = AppDatabase.encrypted(await getOrCreateDatabaseKey());
    final backup = DriveBackup(db);
    await backup.autoBackup();
    await db.close();
  } catch (_) {
    // Silent: auto-backup should never crash.
  }
  channel.invokeMethod('done', null);
}
