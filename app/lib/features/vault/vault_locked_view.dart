import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../widgets/widgets.dart';

/// 18 The closed vault: back button and title over [child] (the passcode pad or the setup steps).
class VaultLockedView extends StatelessWidget {
  const VaultLockedView({super.key, required this.child, this.footer});
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 0),
        child: Row(children: [
          RoundIconButton(
              icon: Icons.chevron_left, label: 'Back', onPressed: () => context.canPop() ? context.pop() : context.go('/today')),
          const SizedBox(width: 16),
          const Expanded(child: AppText.title('Card vault', color: Colors.white)),
        ]),
      ),
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(color: Color(0xFF7143DC), shape: BoxShape.circle),
                child: const Icon(Icons.lock_outline, size: 36, color: Colors.white),
              ),
              const SizedBox(height: 20),
              child,
            ]),
          ),
        ),
      ),
      if (footer != null) Padding(padding: const EdgeInsets.fromLTRB(kPagePadding, 0, kPagePadding, 12), child: footer),
    ]);
  }
}
