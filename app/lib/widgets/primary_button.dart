import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// The big button at the bottom of a page. 56 high.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.section = Section.today,
    this.secondary = false,
    this.color,
    this.textColor,
  });

  /// Text colour for light buttons (yellow, mint).
  final Color? textColor;

  /// A colour of its own (App colours page uses the chosen colour).
  final Color? color;

  final String label;
  final VoidCallback? onPressed;
  final Section section;

  /// Grey button for the less important choice.
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null;
    final bg = color ?? (secondary ? c.control : (c.isBlack ? c.selected : section.main));
    final fg = textColor ?? (secondary ? c.text : Colors.white);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(kRadiusButton),
          child: InkWell(
            borderRadius: BorderRadius.circular(kRadiusButton),
            onTap: onPressed,
            child: Container(
              height: kPrimaryButtonHeight,
              alignment: Alignment.center,
              child: AppText(label, size: TextSizes.body, weight: FontWeight.w700, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}
