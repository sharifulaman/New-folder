import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// Adds one key press to the typed amount text. Max 2 decimals, one dot, no leading zeros.
String applyNumKey(String current, String key) {
  if (key == '⌫') return current.isEmpty ? '' : current.substring(0, current.length - 1);
  if (key == '.') {
    if (current.contains('.')) return current;
    return current.isEmpty ? '0.' : '$current.';
  }
  if (current.contains('.') && current.split('.')[1].length >= 2) return current;
  final digits = current.replaceAll('.', '');
  if (digits.length >= 9) return current;
  if (current == '0') return key == '0' ? current : key;
  return '$current$key';
}

/// 3 x 4 number keys. Calls [onKey] with '0'-'9', '.' or '⌫'.
class NumPad extends StatelessWidget {
  const NumPad({super.key, required this.onKey});
  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'];
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.4,
        children: [
          for (final k in keys)
            Semantics(
              button: true,
              label: k == '⌫' ? 'Delete' : k == '.' ? 'Point' : k,
              child: Material(
                color: c.raised,
                borderRadius: BorderRadius.circular(kRadiusCard),
                child: InkWell(
                  borderRadius: BorderRadius.circular(kRadiusCard),
                  onTap: () => onKey(k),
                  child: Center(
                    child: k == '⌫'
                        ? Icon(Icons.backspace_outlined, color: c.text, size: 28)
                        : AppText(k, size: 30, weight: FontWeight.w700),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
