import 'dart:math';

import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../core/categories.dart';
import '../core/money.dart';
import 'app_text.dart';
import 'category_icon_tile.dart';

/// Yellow vertical bars that move while the phone listens. Still when animations are off.
class WaveformBars extends StatelessWidget {
  const WaveformBars({super.key, required this.level, required this.active});

  /// 0 to 1, how loud it is now.
  final double level;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final still = !active || MediaQuery.disableAnimationsOf(context);
    const heights = [0.25, 0.5, 0.8, 0.45, 1.0, 0.6, 0.9, 0.4, 0.7, 0.3, 0.55, 0.35];
    return SizedBox(
      height: 64,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.center, children: [
        for (var i = 0; i < heights.length; i++)
          AnimatedContainer(
            duration: still ? Duration.zero : const Duration(milliseconds: 120),
            width: 6,
            height: 10 + 54 * heights[i] * (still ? 0.5 : (0.25 + 0.75 * max(level, 0.15))),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(4)),
          ),
      ]),
    );
  }
}

/// The big round mic button. Purple when idle, red while listening.
class MicButton extends StatelessWidget {
  const MicButton({super.key, required this.listening, required this.onPressed});
  final bool listening;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: listening ? 'Stop listening' : 'Start listening',
        child: Material(
          color: listening ? const Color(0xFFD32F2F) : const Color(0xFF7143DC),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(width: 84, height: 84, child: Icon(listening ? Icons.stop_rounded : Icons.mic, size: 40, color: Colors.white)),
          ),
        ),
      );
}

/// One entry heard by voice, on the dark voice page. Tap to change it.
class SpokenEntryTile extends StatelessWidget {
  const SpokenEntryTile({
    super.key,
    required this.category,
    required this.title,
    required this.line,
    required this.paisa,
    required this.onTap,
    this.income = false,
    this.bangla = false,
  });
  final Category category;
  final String title;

  /// "Transport · Cash"
  final String line;
  final int paisa;
  final bool income;
  final bool bangla;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(kRadiusCard),
          child: InkWell(
            borderRadius: BorderRadius.circular(kRadiusCard),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                CategoryIconTile(category),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    AppText.name(title, color: Colors.white),
                    AppText.small(line, color: Colors.white70),
                  ]),
                ),
                const SizedBox(width: 12),
                AppText('${income ? '+' : ''}${formatNumber(paisa, bangla: bangla)}',
                    size: TextSizes.sectionTitle, weight: FontWeight.w700, color: income ? kMint : Colors.white),
              ]),
            ),
          ),
        ),
      );
}
