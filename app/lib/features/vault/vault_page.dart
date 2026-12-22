import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../vault/platform_guards.dart';
import '../../vault/vault_lock.dart';
import '../../widgets/widgets.dart';
import 'my_cards_view.dart';
import 'vault_locked_view.dart';

/// 18 Vault locked and 19 My cards. Opens with fingerprint or screen lock, closes after 30 seconds,
/// closes when the app goes to the background, and cannot be screenshotted.
class VaultPage extends ConsumerStatefulWidget {
  const VaultPage({super.key});

  @override
  ConsumerState<VaultPage> createState() => _VaultPageState();
}

class _VaultPageState extends ConsumerState<VaultPage> with WidgetsBindingObserver {
  late final _lock = ref.read(vaultLockProvider.notifier);
  late final _security = ref.read(screenSecurityProvider);
  String? _problem;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _security.setSecure(true);
    // Start locked, then ask at once.
    Future.microtask(() {
      _lock.lock();
      _open();
    });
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
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) _lock.lock();
  }

  Future<void> _open() async {
    final r = await _lock.unlock();
    if (!mounted) return;
    setState(() => _problem = r == VaultOpenResult.noScreenLock
        ? 'Set a fingerprint or screen lock on this phone first. The vault needs it.'
        : null);
  }

  @override
  Widget build(BuildContext context) {
    final open = ref.watch(vaultLockProvider);
    return Scaffold(
      backgroundColor: kInk,
      body: SafeArea(child: open ? MyCardsView(onClose: () => context.canPop() ? context.pop() : context.go('/today')) : VaultLockedView(onUnlock: _open, problem: _problem)),
    );
  }
}
