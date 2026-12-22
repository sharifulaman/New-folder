import 'package:flutter/material.dart';

import '../app/tokens.dart';
import 'app_text.dart';

/// Day / Week / Month tabs that sit inside a coloured page top. Selected one is yellow.
class HeroTabs extends StatelessWidget {
  const HeroTabs({super.key, required this.labels, required this.index, required this.onChanged, required this.trackColor});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: trackColor, borderRadius: BorderRadius.circular(kRadiusCard)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == index,
              label: labels[i],
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? kYellow : null,
                    borderRadius: BorderRadius.circular(kRadiusButton),
                  ),
                  child: AppText(labels[i], size: TextSizes.body, weight: FontWeight.w700, color: i == index ? kInk : Colors.white),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Small coloured label in a page top: "8% less", "Saved 16,540".
class HeroPill extends StatelessWidget {
  const HeroPill(this.text, {super.key, this.color = kMint});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
        child: AppText(text, size: TextSizes.body, weight: FontWeight.w700, color: const Color(0xFF064A37)),
      );
}

/// Yellow button in a page top ("PDF") or a soft one ("All entries").
class HeroButton extends StatelessWidget {
  const HeroButton({super.key, required this.label, required this.onPressed, this.icon, this.yellow = false, this.expand = false});
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool yellow;

  /// Full width and tall, for the main button of a dark page ("Save both").
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final fg = yellow ? kInk : Colors.white;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: yellow ? kYellow : Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(kRadiusControl),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadiusControl),
          onTap: onPressed,
          child: Container(
            height: expand ? kPrimaryButtonHeight : kIconTile,
            width: expand ? double.infinity : null,
            alignment: expand ? Alignment.center : null,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, size: 20, color: fg), const SizedBox(width: 6)],
              Flexible(
                child: FittedBox(fit: BoxFit.scaleDown, child: AppText(label, size: TextSizes.small, weight: FontWeight.w700, color: fg, maxLines: 1)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
