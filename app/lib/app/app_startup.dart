import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/categories.dart';
import '../data/providers.dart';
import '../email/gmail_reader.dart';
import '../platform/phone_schedule.dart';
import '../update/patch_service.dart';
import '../update/update_service.dart';
import 'router.dart';

/// Things done once when the app opens, behind the screens:
/// - opens the page a tapped notification points to,
/// - plans the nightly summary and the daily update check,
/// - says "Small fix added by itself" after a Shorebird patch,
/// - reads new bank emails if email is on.
class AppStartup extends ConsumerStatefulWidget {
  const AppStartup({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends ConsumerState<AppStartup> {
  static const _channel = MethodChannel('takzo/schedule');

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openRoute') _open(call.arguments as String?);
    });
    Future.microtask(_run);
  }

  void _open(String? route) {
    if (route == null || !ref.read(settingsProvider).onboarded) return;
    router.push(route);
  }

  Future<void> _run() async {
    try {
      final s = ref.read(settingsProvider);
      CategoryColours.applyCustom(s.categoryColours);
      final schedule = ref.read(phoneScheduleProvider);
      await schedule.setUpdateCheck(on: true, wifiDownload: s.autoUpdate);
      if (s.nightlySummary) await schedule.setNightlySummary(true);
      await schedule.setDriveBackup(s.driveBackupOn);

      final route = await _channel.invokeMethod<String>('takeRoute');
      if (route != null) {
        // Wait for the loading page to finish first.
        await Future.delayed(const Duration(seconds: 2));
        _open(route);
      }

      final patch = await ref.read(patchServiceProvider).currentPatch();
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt('lastPatch');
      if (patch != null && last != null && patch > last) {
        final bn = s.bangla;
        await _channel.invokeMethod('notify', {
          'title': bn ? 'ছোট আপডেট হয়ে গেছে' : 'Small fix added by itself',
          'body': bn ? 'কিছু করতে হবে না।' : 'Nothing to do.',
        });
      }
      if (patch != null) await prefs.setInt('lastPatch', patch);

      if (s.tellUpdate) {
        try {
          final info = await ref.read(updateServiceProvider).check().timeout(const Duration(seconds: 20));
          if (info != null && prefs.getInt('notifiedBuild') != info.build) {
            await prefs.setInt('notifiedBuild', info.build);
            final bn = s.bangla;
            await _channel.invokeMethod('notify', {
              'title': bn ? 'নতুন ভার্সন এসেছে' : 'New Takzo version',
              'body': bn ? 'সেটিংস > অ্যাপ আপডেটে গিয়ে ইনস্টল করুন।' : 'Settings > App update to install.',
            });
          }
        } catch (_) {
          // Offline or no release yet.
        }
      }

      if (s.emailOn) {
        try {
          await ref.read(gmailReaderProvider).sync(days: 7);
        } catch (_) {
          // Auth expired or no internet — the user can reconnect in Settings.
        }
      }
    } on MissingPluginException {
      // Tests and desktop: no Android here.
    } catch (_) {
      // Never stop the app for these extras.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
