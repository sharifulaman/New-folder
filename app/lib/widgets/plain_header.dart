import 'package:flutter/material.dart';

import '../app/tokens.dart';
import 'app_text.dart';

/// Header of a white main page: "Goals  লক্ষ্য" and a button on the right.
class PlainHeader extends StatelessWidget {
  const PlainHeader({super.key, required this.title, this.bn, this.trailing});
  final String title;
  final String? bn;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 16, kPagePadding, 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              AppText(title, size: 34, weight: FontWeight.w700),
              if (bn != null) ...[const SizedBox(width: 8), AppText.small(bn!)],
            ]),
          ),
        ),
        const SizedBox(width: 12),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// Soft grey button with an optional icon ("+ New goal").
class SoftButton extends StatelessWidget {
  const SoftButton({super.key, required this.label, required this.onPressed, this.icon});
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: const Color(0xFFEDF0F7),
        borderRadius: BorderRadius.circular(kRadiusControl),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadiusControl),
          onTap: onPressed,
          child: Container(
            height: kIconTile + 4,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 20, color: kInk), const SizedBox(width: 6)],
              AppText(label, size: TextSizes.body, weight: FontWeight.w700, color: kInk),
            ]),
          ),
        ),
      ),
    );
  }
}
