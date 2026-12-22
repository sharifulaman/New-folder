import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'platform_guards.dart';
import 'vault_passcode.dart';

/// Is the card vault open? It opens with the vault passcode (or the fingerprint, when switched on
/// in Settings), every time, and closes itself after 30 seconds. Leaving the app also closes it.
class VaultLock extends Notifier<bool> {
  static const openFor = Duration(seconds: 30);
  Timer? _timer;

  @override
  bool build() {
    ref.onDispose(() => _timer?.cancel());
    return false;
  }

  /// Fingerprint only: the passcode pad is the fallback, not the phone's PIN.
  Future<bool> unlockWithFingerprint() async {
    final ok = await ref.read(deviceAuthProvider).authenticate('Open your card vault', fingerprintOnly: true);
    if (!ok || !ref.mounted) return false;
    _open();
    return true;
  }

  Future<PasscodeResult> unlockWithPasscode(String code) async {
    final p = ref.read(vaultPasscodeProvider);
    if (await p.waitLeft() > Duration.zero) return PasscodeResult.wait;
    if (!await p.check(code)) return await p.waitLeft() > Duration.zero ? PasscodeResult.wait : PasscodeResult.wrong;
    if (!ref.mounted) return PasscodeResult.wrong;
    _open();
    return PasscodeResult.opened;
  }

  /// Right after the user made the first passcode: they just proved it, so open.
  void openAfterSetup() => _open();

  void _open() {
    state = true;
    _startTimer();
  }

  void lock() {
    _timer?.cancel();
    if (ref.mounted) state = false;
  }

  /// While a form is open the clock waits. [resume] starts the full 30 seconds again.
  void pause() => _timer?.cancel();

  void resume() {
    if (ref.mounted && state) _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(openFor, lock);
  }
}

enum PasscodeResult { opened, wrong, wait }

final vaultLockProvider = NotifierProvider<VaultLock, bool>(VaultLock.new);
