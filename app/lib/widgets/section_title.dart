import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// Heading above a list, with an optional link on the right ("See all") or a small total.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.right, this.onRight, this.trailingText, this.section = Section.today, this.bangla});

  /// Bangla shown beside the title (smaller).
  final String? bangla;
  final String title;
  final String? right;
  final VoidCallback? onRight;
  final String? trailingText;
  final Section section;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 20, kPagePadding, 8),
      child: Row(children: [
        Expanded(child: bangla == null ? AppText.section(title) : TitleWithBangla(title, bangla!)),
        if (trailingText != null) AppText.small(trailingText!),
        if (right != null)
          InkWell(
            onTap: onRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: kTouchMin),
              child: Align(
                widthFactor: 1,
                child: AppText(right!, size: TextSizes.small, weight: FontWeight.w600, color: c.sectionAccent(section)),
              ),
            ),
          ),
      ]),
    );
  }
}
