import 'package:flutter/material.dart';

import '../app/tokens.dart';
import 'app_text.dart';

/// "Money in  আয়      45,000" with a coloured icon tile on the left.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.icon, required this.color, required this.label, required this.bn, required this.value, this.valueColor});
  final IconData icon;
  final Color color;
  final String label;
  final String bn;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPagePadding, vertical: 7),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(kRadiusIconTile)),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Flexible(flex: 2, child: AppText.name(label)),
            const SizedBox(width: 6),
            Flexible(child: AppText.small(bn)),
          ]),
        ),
        AppText(value, size: TextSizes.sectionTitle + 2, weight: FontWeight.w700, color: valueColor),
      ]),
    );
  }
}
