import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../vault/platform_guards.dart';
import '../../vault/vault_passcode.dart';
import '../../widgets/widgets.dart';
import '../vault/passcode_pad.dart';

/// Make or change the card vault passcode. Changing asks for the current one first.
class PasscodePage extends ConsumerStatefulWidget {
  const PasscodePage({super.key});

  @override
  ConsumerState<PasscodePage> createState() => _PasscodePageState();
}

class _PasscodePageState extends ConsumerState<PasscodePage> {
  late final _security = ref.read(screenSecurityProvider);

  @override
  void initState() {
    super.initState();
    _security.setSecure(true);
  }

  @override
  void dispose() {
    _security.setSecure(false);
    super.dispose();
  }

  Future<String?> _checkCurrent(String code) async {
    final p = ref.read(vaultPasscodeProvider);
    if (await p.check(code)) return null;
    final wait = await p.waitLeft();
    return wait > Duration.zero ? 'Too many wrong tries. Try again in ${wait.inSeconds + 1} seconds.' : 'Wrong passcode. Please try again.';
  }

  Future<void> _save(String code) async {
    await ref.read(vaultPasscodeProvider).set(code);
    ref.invalidate(vaultLockSetupProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(behavior: SnackBarBehavior.floating, content: AppText.body('Vault passcode saved.', color: Colors.white)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(vaultLockSetupProvider).value;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          BackTitleBar(title: setup?.passcodeSet == true ? 'Change passcode' : 'Make a passcode'),
          Expanded(
            child: setup == null
                ? const SizedBox.shrink()
                : Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                      child: PasscodeSetup(
                        askCurrent: setup.passcodeSet ? _checkCurrent : null,
                        firstMessage: setup.passcodeSet ? null : 'The card vault will open only with this passcode.',
                        onDone: _save,
                      ),
                    ),
                  ),
          ),
        ]),
      ),
    );
  }
}
