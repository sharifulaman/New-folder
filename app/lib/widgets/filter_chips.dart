import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// A row of small filter buttons: All, Spent, Received, Moved.
class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.labels, required this.index, required this.onChanged, this.section = Section.today});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final Section section;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: kTouchMin,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final on = i == index;
          return Semantics(
            button: true,
            selected: on,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: on ? (c.isBlack ? c.selected : section.main) : c.control,
                  borderRadius: BorderRadius.circular(kRadiusControl),
                ),
                child: AppText(labels[i], size: TextSizes.small, weight: FontWeight.w600, color: on ? Colors.white : c.text),
              ),
            ),
          );
        },
      ),
    );
  }
}
