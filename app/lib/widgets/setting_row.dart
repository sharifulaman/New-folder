import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// One line in Settings: icon, label, value on the right, tap to change.
class SettingRow extends StatelessWidget {
  const SettingRow({super.key, required this.icon, required this.label, this.value, this.onTap, this.child});
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  /// Replaces the value with a widget (for example a switch or tabs).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: kPagePadding, vertical: 8),
          child: Row(children: [
            Icon(icon, size: 24, color: c.subText),
            const SizedBox(width: 16),
            Expanded(child: AppText.name(label)),
            if (child != null) child!,
            if (value != null) AppText(value!, size: TextSizes.body, weight: FontWeight.w700),
            if (onTap != null) Icon(Icons.chevron_right, color: c.subText),
          ]),
        ),
      ),
    );
  }
}
