import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../core/categories.dart';
import 'app_text.dart';

/// The 8 category buttons, 4 in a row. The chosen one gets a coloured border.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({super.key, required this.selected, required this.onSelect, this.bangla = false});
  final Category? selected;
  final ValueChanged<Category> onSelect;
  final bool bangla;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.12,
        children: [
          for (final cat in Category.values)
            Semantics(
              button: true,
              selected: cat == selected,
              label: cat.en,
              child: GestureDetector(
                onTap: () => onSelect(cat),
                child: Container(
                  decoration: BoxDecoration(
                    color: cat.tint,
                    borderRadius: BorderRadius.circular(kRadiusCard),
                    border: Border.all(
                      color: cat == selected ? cat.iconColor : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(cat.icon, size: 26, color: cat.iconColor),
                    const SizedBox(height: 4),
                    AppText(bangla ? cat.bn : cat.en,
                        size: TextSizes.smallest, weight: FontWeight.w700, color: cat.iconColor),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
