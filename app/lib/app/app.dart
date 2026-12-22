import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import '../data/settings.dart';
import 'app_startup.dart';
import 'router.dart';
import 'sms_watcher.dart';
import 'theme.dart';
import '../core/words.dart';

class TakzoApp extends ConsumerWidget {
  const TakzoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsStateProvider);
    final look = s.look;
    return MaterialApp.router(
      title: 'Takzo',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      builder: (context, child) => AppLanguage(
        bangla: s.bangla,
        child: AppStartup(child: SmsWatcher(child: child ?? const SizedBox())),
      ),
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

/// Paints every widget again. Used after the app colours change, because section colours are read directly.
void repaintWholeApp() {
  void mark(Element e) {
    e.markNeedsBuild();
    e.visitChildren(mark);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(mark);
}
