import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'platform_guards.dart';

/// Is the card vault open? It opens with the fingerprint or screen lock, every time,
/// and closes itself after 30 seconds. Leaving the app also closes it.
class VaultLock extends Notifier<bool> {
  static const openFor = Duration(seconds: 30);
  Timer? _timer;

  @override
  bool build() {
    ref.onDispose(() => _timer?.cancel());
    return false;
  }

  /// Why it could not open: null when it did open or the user just cancelled.
  Future<VaultOpenResult> unlock() async {
    final auth = ref.read(deviceAuthProvider);
    if (!await auth.isAvailable()) return VaultOpenResult.noScreenLock;
    if (!await auth.authenticate('Open your card vault')) return VaultOpenResult.cancelled;
    if (!ref.mounted) return VaultOpenResult.cancelled;
    state = true;
    _startTimer();
    return VaultOpenResult.opened;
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

enum VaultOpenResult { opened, cancelled, noScreenLock }

final vaultLockProvider = NotifierProvider<VaultLock, bool>(VaultLock.new);
