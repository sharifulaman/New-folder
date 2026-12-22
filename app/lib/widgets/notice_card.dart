import 'package:flutter/material.dart';

import '../app/tokens.dart';
import 'app_text.dart';

/// Yellow card ("2 messages to check"). Same colours in every mode.
class NoticeCard extends StatelessWidget {
  const NoticeCard({super.key, required this.title, required this.text, this.onTap});
  final String title;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFFFF1C2);
    const ink = Color(0xFF5A4300);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 16, kPagePadding, 0),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(kRadiusCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadiusCard),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Icon(Icons.error_outline, size: 28, color: ink),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AppText(title, size: TextSizes.body, weight: FontWeight.w700, color: kInk),
                  AppText(text, size: TextSizes.small, color: ink),
                ]),
              ),
              const Icon(Icons.chevron_right, color: kInk),
            ]),
          ),
        ),
      ),
    );
  }
}
