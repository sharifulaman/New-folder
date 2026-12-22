import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../vault/platform_guards.dart';
import '../../vault/vault_lock.dart';
import '../../vault/vault_passcode.dart';
import '../../widgets/widgets.dart';
import 'my_cards_view.dart';
import 'passcode_pad.dart';
import 'vault_locked_view.dart';

/// 18 Vault locked and 19 My cards. Opens with the vault passcode, or the fingerprint when it is
/// switched on in Settings. Closes after 30 seconds, closes when the app goes to the background,
/// and cannot be screenshotted.
class VaultPage extends ConsumerStatefulWidget {
  const VaultPage({super.key});

  @override
  ConsumerState<VaultPage> createState() => _VaultPageState();
}

class _VaultPageState extends ConsumerState<VaultPage> with WidgetsBindingObserver {
  late final _lock = ref.read(vaultLockProvider.notifier);
  late final _security = ref.read(screenSecurityProvider);
  String? _problem;

  /// True after "Forgot passcode?" passed the phone's own lock: make a new passcode.
  bool _resetting = false;
  bool _askedFingerprint = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _security.setSecure(true);
    ref.invalidate(vaultLockSetupProvider);
    // Start locked.
    Future.microtask(_lock.lock);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _security.setSecure(false);
    Future.microtask(_lock.lock);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) {
      _lock.lock();
      _askedFingerprint = false;
    }
  }

  Future<void> _fingerprint() async {
    _askedFingerprint = true;
    await _lock.unlockWithFingerprint();
  }

  Future<void> _passcode(String code) async {
    final r = await _lock.unlockWithPasscode(code);
    if (!mounted) return;
    if (r == PasscodeResult.opened) {
      setState(() => _problem = null);
      return;
    }
    final wait = await ref.read(vaultPasscodeProvider).waitLeft();
    if (!mounted) return;
    setState(() => _problem = r == PasscodeResult.wait
        ? 'Too many wrong tries. Try again in ${wait.inSeconds + 1} seconds.'
        : 'Wrong passcode. Please try again.');
  }

  Future<void> _forgot() async {
    final auth = ref.read(deviceAuthProvider);
    if (!await auth.isAvailable()) {
      setState(() => _problem = 'To make a new passcode, set a screen lock on this phone first.');
      return;
    }
    if (!await auth.authenticate('Make a new vault passcode')) return;
    if (mounted) setState(() => _resetting = true);
  }

  Future<void> _saveNew(String code) async {
    await ref.read(vaultPasscodeProvider).set(code);
    ref.invalidate(vaultLockSetupProvider);
    if (!mounted) return;
    setState(() {
      _resetting = false;
      _problem = null;
    });
    _lock.openAfterSetup();
  }

  @override
  Widget build(BuildContext context) {
    final open = ref.watch(vaultLockProvider);
    final setup = ref.watch(vaultLockSetupProvider).value;
    final close = () => context.canPop() ? context.pop() : context.go('/today');

    Widget body;
    if (open) {
      body = MyCardsView(onClose: close);
    } else if (setup == null) {
      body = const SizedBox.shrink();
    } else if (!setup.passcodeSet || _resetting) {
      body = VaultLockedView(
        child: PasscodeSetup(
          dark: true,
          firstMessage: 'Your cards will open only with this passcode.',
          onDone: _saveNew,
        ),
      );
    } else {
      // Ask for the fingerprint once on arrival when it is switched on.
      if (setup.useFingerprint && !_askedFingerprint) {
        _askedFingerprint = true;
        Future.microtask(_fingerprint);
      }
      body = VaultLockedView(
        footer: TextButton(
          onPressed: _forgot,
          child: const AppText('Forgot passcode?', size: TextSizes.body, weight: FontWeight.w700, color: kYellow),
        ),
        child: PasscodePad(
          dark: true,
          title: 'Type your vault passcode',
          message: _problem ?? 'The vault closes itself after 30 seconds.',
          problem: _problem != null,
          onFingerprint: setup.useFingerprint ? _fingerprint : null,
          onComplete: _passcode,
        ),
      );
    }

    return Scaffold(backgroundColor: kInk, body: SafeArea(child: body));
  }
}
