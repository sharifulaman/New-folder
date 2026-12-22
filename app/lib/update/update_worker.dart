import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'update_service.dart';

/// Once a day in the background (UpdateWorker.kt): is there a big update? Download it on Wi-Fi
/// if "Update by itself" is on, then show the notice if "Tell me first" is on.
@pragma('vm:entry-point')
Future<void> updateWorkerMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  const channel = MethodChannel('takzo/background');
  try {
    final prefs = await SharedPreferences.getInstance();
    final service = UpdateService(channel: channel);
    final info = await service.check();
    if (info != null && prefs.getInt('notifiedBuild') != info.build) {
      final auto = prefs.getBool('autoUpdate') ?? true;
      if (auto && await service.onWifi()) await service.download(info);
      if (prefs.getBool('tellUpdate') ?? true) {
        final bn = prefs.getString('language') == 'bn';
        final news = info.news(bn).take(3).join(bn ? ', ' : ', ');
        await channel.invokeMethod('notify', {
          'title': bn ? 'নতুন আপডেট এসেছে' : 'A new update is ready',
          'body': '$news. ${info.sizeMb} MB.',
          'update': bn ? 'আপডেট' : 'Update',
          'later': bn ? 'পরে' : 'Later',
        });
        await prefs.setInt('notifiedBuild', info.build);
      }
    }
  } catch (_) {
    // No internet or no update file: try again tomorrow.
  } finally {
    await channel.invokeMethod('done');
  }
}
