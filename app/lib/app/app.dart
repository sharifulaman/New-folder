import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../data/settings.dart';
import 'router.dart';
import 'sms_watcher.dart';
import 'theme.dart';

class TakzoApp extends ConsumerWidget {
  const TakzoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(settingsStateProvider).look;
    return MaterialApp.router(
      title: 'Takzo',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      builder: (context, child) => SmsWatcher(child: child ?? const SizedBox()),
      theme: buildTheme(AppColors.light),
      darkTheme: buildTheme(look == Look.black ? AppColors.black : AppColors.dark),
      themeMode: switch (look) {
        Look.light => ThemeMode.light,
        Look.dark || Look.black => ThemeMode.dark,
        Look.auto => ThemeMode.system,
      },
    );
  }
}
