import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// Plain text button under a primary button ("Not now, I will type").
class TextLinkButton extends StatelessWidget {
  const TextLinkButton({super.key, required this.label, required this.onPressed, this.section = Section.today});
  final String label;
  final VoidCallback onPressed;
  final Section section;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          height: kTouchMin + 8,
          alignment: Alignment.center,
          child: AppText(label, size: TextSizes.body, weight: FontWeight.w700, color: context.colors.sectionAccent(section)),
        ),
      ),
    );
  }
}

/// Small grey line under a page title ("Tap an answer...").
class HintLine extends StatelessWidget {
  const HintLine(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(kPagePadding, 0, kPagePadding, 16),
        child: AppText.small(text, maxLines: 3),
      );
}
