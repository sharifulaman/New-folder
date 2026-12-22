import 'package:flutter/material.dart';

import '../app/tokens.dart';
import 'app_text.dart';

/// Wide dark button with an icon and an arrow ("Open card vault").
class DarkBannerButton extends StatelessWidget {
  const DarkBannerButton({super.key, required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 16, kPagePadding, 0),
      child: Semantics(
        button: true,
        label: label,
        child: Material(
          color: const Color(0xFF0F1630),
          borderRadius: BorderRadius.circular(kRadiusCard),
          child: InkWell(
            borderRadius: BorderRadius.circular(kRadiusCard),
            onTap: onPressed,
            child: Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(children: [
                Icon(icon, color: Colors.white),
                const SizedBox(width: 14),
                Expanded(child: AppText(label, size: TextSizes.body, weight: FontWeight.w700, color: Colors.white)),
                const Icon(Icons.chevron_right, color: Colors.white),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
