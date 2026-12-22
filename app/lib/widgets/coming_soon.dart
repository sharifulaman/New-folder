import 'package:flutter/material.dart';

import '../app/tokens.dart';
import 'empty_state.dart';
import 'section_page.dart';

/// Placeholder for pages built in a later phase.
class ComingSoon extends StatelessWidget {
  const ComingSoon({super.key, required this.section, required this.title, required this.phase});
  final Section section;
  final String title;
  final int phase;

  @override
  Widget build(BuildContext context) {
    return SectionPage(
      section: section,
      title: title,
      child: EmptyState(title: 'Coming in phase $phase', text: 'This page is not built yet.'),
    );
  }
}
