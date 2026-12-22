import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'app_text.dart';

/// "No spending yet today", with the tiger.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, this.text});
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const EmptyStateTiger(),
          const SizedBox(height: 16),
          AppText.section(title, align: TextAlign.center),
          if (text != null) ...[const SizedBox(height: 4), AppText.small(text!, align: TextAlign.center, maxLines: 3)],
        ]),
      ),
    );
  }
}

/// Just the tiger picture, for Welcome and empty pages.
class EmptyStateTiger extends StatelessWidget {
  const EmptyStateTiger({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.29),
        child: SvgPicture.asset('assets/icons/tiger.svg', width: size, height: size),
      );
}
