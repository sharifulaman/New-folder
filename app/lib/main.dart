import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'data/database.dart';
import 'data/providers.dart';
import 'data/secure_key.dart';
import 'data/settings.dart';
import 'widgets/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Draw the loading screen at once. Android shows its own start screen only until this first picture,
  // so the phone goes straight to the rickshaw instead of a plain colour while the lock opens.
  runApp(_FirstPicture(iconId: AppSettings(prefs).appIcon));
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

/// Same picture as LoadingPage, shown before the database is open.
class _FirstPicture extends StatelessWidget {
  const _FirstPicture({required this.iconId});
  final String iconId;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: LoadingView(icon: AppIconTile.of(iconId, size: 64), progress: 0, step: 'Opening your lock', stepBn: 'লক খুলছে'),
    );
  }
}
