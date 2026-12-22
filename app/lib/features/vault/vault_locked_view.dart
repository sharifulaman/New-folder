import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../widgets/widgets.dart';

/// 18 The closed vault: a big fingerprint and an Unlock button.
class VaultLockedView extends StatelessWidget {
  const VaultLockedView({super.key, required this.onUnlock, this.problem});
  final VoidCallback onUnlock;
  final String? problem;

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
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Material(
                color: const Color(0xFF7143DC),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onUnlock,
                  child: const SizedBox(width: 168, height: 168, child: Icon(Icons.fingerprint, size: 96, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 28),
              const AppText('Touch the sensor to open', size: TextSizes.sectionTitle + 2, weight: FontWeight.w700, color: Colors.white, align: TextAlign.center, maxLines: 2),
              const SizedBox(height: 10),
              AppText.body(problem ?? 'Your cards are locked on this phone. The vault closes itself after 30 seconds.',
                  color: problem == null ? Colors.white70 : kYellow, align: TextAlign.center),
            ]),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(kPagePadding),
        child: HeroButton(label: 'Unlock', yellow: true, expand: true, onPressed: onUnlock),
      ),
    ]);
  }
}
