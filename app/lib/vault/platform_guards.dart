import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

/// Things only the phone can do for the card vault. Screens use these small interfaces,
/// so tests can swap in fakes.

/// Fingerprint, face or the phone's screen lock.
abstract class DeviceAuth {
  /// True when the phone has a screen lock or fingerprint set up.
  Future<bool> isAvailable();

  /// True when a fingerprint (or face) is enrolled on this phone.
  Future<bool> hasFingerprint();

  /// Asks the user. False when they cancel or fail.
  /// [fingerprintOnly]: no PIN or pattern fallback, only the sensor.
  Future<bool> authenticate(String reason, {bool fingerprintOnly = false});
}

class LocalDeviceAuth implements DeviceAuth {
  final _auth = LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } on Exception {
      return false;
    }
  }

  @override
  Future<bool> hasFingerprint() async {
    try {
      if (!await _auth.canCheckBiometrics) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Exception {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason, {bool fingerprintOnly = false}) async {
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: fingerprintOnly);
    } on Exception {
      return false;
    }
  }
}

/// No screenshots, and a blank preview in the recent-apps list (FLAG_SECURE).
abstract class ScreenSecurity {
  Future<void> setSecure(bool on);
}

/// Clipboard for card numbers: marked sensitive, cleared after 30 seconds.
abstract class SensitiveClipboard {
  Future<void> copy(String text, {Duration clearAfter = const Duration(seconds: 30)});
}

class AndroidGuards implements ScreenSecurity, SensitiveClipboard {
  static const _channel = MethodChannel('takzo/screen');

  @override
  Future<void> setSecure(bool on) async {
    try {
      await _channel.invokeMethod('setSecure', {'on': on});
    } on MissingPluginException {
      // Not Android (tests, desktop).
    }
  }

  @override
  Future<void> copy(String text, {Duration clearAfter = const Duration(seconds: 30)}) async {
    try {
      await _channel.invokeMethod('copySensitive', {'text': text, 'clearAfterMs': clearAfter.inMilliseconds});
    } on MissingPluginException {
      await Clipboard.setData(ClipboardData(text: text));
    }
  }
}

final deviceAuthProvider = Provider<DeviceAuth>((ref) => LocalDeviceAuth());
final _guards = AndroidGuards();
final screenSecurityProvider = Provider<ScreenSecurity>((ref) => _guards);
final sensitiveClipboardProvider = Provider<SensitiveClipboard>((ref) => _guards);
