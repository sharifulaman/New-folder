import 'package:flutter/material.dart';

import '../app/tokens.dart';

/// Small square icon button, used in page tops (back, settings, vault).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.label,
    this.background,
    this.color,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String label;
  final Color? background;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: background ?? Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(kRadiusControl),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadiusControl),
          onTap: onPressed,
          child: SizedBox(
            width: kIconTile,
            height: kIconTile,
            child: Icon(icon, size: 24, color: color ?? Colors.white),
          ),
        ),
      ),
    );
  }
}
