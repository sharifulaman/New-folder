import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Background jobs and notification permission (Schedules in MainActivity). Tests use a fake.
abstract class PhoneSchedule {
  /// Asks for notification permission (Android 13+). True when allowed.
  Future<bool> askNotifications();
  Future<void> setNightlySummary(bool on);

  /// Once-a-day check for a big update. [wifiDownload]: download by itself on Wi-Fi.
  Future<void> setUpdateCheck({required bool on, required bool wifiDownload});
}

class AndroidPhoneSchedule implements PhoneSchedule {
  static const _c = MethodChannel('takzo/schedule');

  Future<T?> _call<T>(String m, [Object? args]) async {
    try {
      return await _c.invokeMethod<T>(m, args);
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> askNotifications() async => await _call<bool>('askNotifications') ?? false;

  @override
  Future<void> setNightlySummary(bool on) => _call('setNightlySummary', on);

  @override
  Future<void> setUpdateCheck({required bool on, required bool wifiDownload}) =>
      _call('setUpdateCheck', {'on': on, 'wifi': wifiDownload});
}

final phoneScheduleProvider = Provider<PhoneSchedule>((ref) => AndroidPhoneSchedule());
