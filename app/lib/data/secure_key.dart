import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The database key. Made once, kept in Android Keystore. Never in code, never in a file.
Future<String> getOrCreateDatabaseKey([FlutterSecureStorage? storage]) async {
  final s = storage ?? const FlutterSecureStorage();
  const name = 'db_key_v1';
  final existing = await s.read(key: name);
  if (existing != null) return existing;
  final rnd = Random.secure();
  final key = List.generate(32, (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  await s.write(key: name, value: key);
  return key;
}
