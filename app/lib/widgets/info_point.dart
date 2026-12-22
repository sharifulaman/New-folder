import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// Icon tile with a bold line and a small line. Used on the Allow SMS page.
class InfoPoint extends StatelessWidget {
  const InfoPoint({super.key, required this.icon, required this.title, required this.text, this.section = Section.today});
  final IconData icon;
  final String title;
  final String text;
  final Section section;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Container(
          width: kIconTile,
          height: kIconTile,
          decoration: BoxDecoration(
            color: c.isBlack || c.sheet != Colors.white ? c.raised : section.tint,
            borderRadius: BorderRadius.circular(kRadiusIconTile),
          ),
          child: Icon(icon, color: c.sectionAccent(section), size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppText.name(title, maxLines: 2),
            AppText.small(text, maxLines: 2),
          ]),
        ),
      ]),
    );
  }
}
