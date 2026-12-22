import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// "Price ........ Tk 60,000" with a thin line under it. Used on details and plan pages.
class LineItem extends StatelessWidget {
  const LineItem(this.label, this.value, {super.key, this.dark = false});
  final String label;
  final String value;

  /// For the dark vault page.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: dark ? Colors.white24 : c.line))),
      child: Row(children: [
        AppText.small(label, color: dark ? Colors.white70 : null),
        const SizedBox(width: 16),
        Expanded(child: AppText(value, size: TextSizes.body, weight: FontWeight.w700, color: dark ? Colors.white : null, align: TextAlign.end, maxLines: 3)),
      ]),
    );
  }
}
