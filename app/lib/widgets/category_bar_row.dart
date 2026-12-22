import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import '../core/categories.dart';
import '../core/money.dart';
import 'app_text.dart';

/// "Groceries বাজার    38%  3,420" with a coloured bar under it.
class CategoryBarRow extends StatelessWidget {
  const CategoryBarRow({super.key, required this.category, required this.paisa, required this.share, required this.bar, this.bangla = false});
  final Category category;
  final int paisa;

  /// 0 to 1: share of the total (the percent).
  final double share;

  /// 0 to 1: bar length, against the biggest row.
  final double bar;
  final bool bangla;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPagePadding, vertical: 8),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: category.solid, borderRadius: BorderRadius.circular(kRadiusIconTile)),
          child: Icon(category.icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              Flexible(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: category.en, style: TextStyle(fontWeight: FontWeight.w700, fontSize: TextSizes.body, color: c.text)),
                    TextSpan(text: ' ${category.bn}', style: TextStyle(fontSize: TextSizes.small, color: c.subText)),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: kFontFamily),
                ),
              ),
              const SizedBox(width: 8),
              AppText.small('${(share * 100).round()}%'),
              const SizedBox(width: 8),
              AppText(formatWhole(paisa, bangla: bangla), size: TextSizes.body, weight: FontWeight.w700),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 10,
                child: LayoutBuilder(
                  builder: (_, box) => Stack(children: [
                    Container(color: c.control),
                    Container(width: box.maxWidth * bar.clamp(0.0, 1.0), color: category.solid),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
