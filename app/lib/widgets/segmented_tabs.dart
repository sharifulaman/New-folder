import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// Pill tabs like Spent / Received / Moved, or Day / Week / Month.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: kPagePadding),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.control, borderRadius: BorderRadius.circular(kRadiusCard)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == index,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? c.selected : null,
                    borderRadius: BorderRadius.circular(kRadiusButton),
                  ),
                  child: AppText(labels[i], size: TextSizes.body, weight: FontWeight.w600),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
