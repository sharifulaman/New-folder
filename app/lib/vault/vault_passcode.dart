import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card_secrets.dart';
import 'platform_guards.dart';

/// The vault's own 4-digit passcode, and the "open with fingerprint" choice.
/// Kept in the same Keystore storage as the card numbers. Only a salted hash of the
/// passcode is kept, never the digits.
class VaultPasscode {
  VaultPasscode(this._store, {DateTime Function()? now}) : _now = now ?? DateTime.now;
  final CardSecrets _store;
  final DateTime Function() _now;

  static const length = 4;

  /// After this many wrong tries in a row, the pad waits [waitAfterWrong].
  static const triesBeforeWait = 5;
  static const waitAfterWrong = Duration(seconds: 30);

  static const _hashKey = 'vault.passcode.hash';
  static const _saltKey = 'vault.passcode.salt';
  static const _wrongKey = 'vault.passcode.wrong';
  static const _waitKey = 'vault.passcode.waitUntil';
  static const _fingerKey = 'vault.fingerprint';

  Future<bool> isSet() async => (await _store.read(_hashKey)) != null;

  Future<void> set(String code) async {
    assert(code.length == length);
    final salt = base64Encode(List.generate(16, (_) => Random.secure().nextInt(256)));
    await _store.write(_saltKey, salt);
    await _store.write(_hashKey, _hash(salt, code));
    await _store.delete(_wrongKey);
    await _store.delete(_waitKey);
  }

  /// How long the user must still wait before trying again. Zero when they can try now.
  Future<Duration> waitLeft() async {
    final until = int.tryParse(await _store.read(_waitKey) ?? '');
    if (until == null) return Duration.zero;
    final left = DateTime.fromMillisecondsSinceEpoch(until).difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  /// True when [code] is right. Wrong tries are counted; while waiting, every try is refused.
  Future<bool> check(String code) async {
    if (await waitLeft() > Duration.zero) return false;
    final salt = await _store.read(_saltKey);
    final hash = await _store.read(_hashKey);
    if (salt == null || hash == null) return false;
    if (_hash(salt, code) == hash) {
      await _store.delete(_wrongKey);
      return true;
    }
    final wrong = (int.tryParse(await _store.read(_wrongKey) ?? '') ?? 0) + 1;
    if (wrong >= triesBeforeWait) {
      await _store.write(_waitKey, '${_now().add(waitAfterWrong).millisecondsSinceEpoch}');
      await _store.delete(_wrongKey);
    } else {
      await _store.write(_wrongKey, '$wrong');
    }
    return false;
  }

  Future<bool> fingerprintOn() async => (await _store.read(_fingerKey)) == '1';

  Future<void> setFingerprintOn(bool on) => on ? _store.write(_fingerKey, '1') : _store.delete(_fingerKey);

  static String _hash(String salt, String code) => sha256.convert(utf8.encode('$salt:$code')).toString();
}

final vaultPasscodeProvider = Provider<VaultPasscode>((ref) => VaultPasscode(ref.watch(cardSecretsProvider)));

/// What the Settings page and the vault need to know about the vault lock.
class VaultLockSetup {
  const VaultLockSetup({required this.passcodeSet, required this.fingerprintOn, required this.phoneHasFingerprint});
  final bool passcodeSet;
  final bool fingerprintOn;
  final bool phoneHasFingerprint;

  /// Fingerprint is used only when it is switched on and still enrolled on the phone.
  bool get useFingerprint => fingerprintOn && phoneHasFingerprint;
}

final vaultLockSetupProvider = FutureProvider<VaultLockSetup>((ref) async {
  final p = ref.watch(vaultPasscodeProvider);
  return VaultLockSetup(
    passcodeSet: await p.isSet(),
    fingerprintOn: await p.fingerprintOn(),
    phoneHasFingerprint: await ref.watch(deviceAuthProvider).hasFingerprint(),
  );
});
