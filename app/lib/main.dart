import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'data/database.dart';
import 'data/providers.dart';
import 'data/secure_key.dart';
import 'data/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final key = await getOrCreateDatabaseKey();
  final db = AppDatabase.encrypted(key);
  runApp(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      settingsProvider.overrideWithValue(AppSettings(prefs)),
    ],
    child: const TakzoApp(),
  ));
}
