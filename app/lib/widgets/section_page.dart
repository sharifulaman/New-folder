import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// A main page: coloured top (title, small line, buttons, hero) and a rounded sheet below.
/// Pages only pass what goes in each part.
class SectionPage extends StatelessWidget {
  const SectionPage({
    super.key,
    required this.section,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.leading,
    this.hero,
    required this.child,
  });

  final Section section;
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Button before the title, for example Back.
  final Widget? leading;

  /// Extra area inside the coloured top, under the title (for example the wallet).
  final Widget? hero;

  /// Content of the white sheet.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = c.sectionTop(section);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: ColoredBox(
        color: top,
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  kPagePadding,
                  16,
                  kPagePadding,
                  16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText.title(title, color: Colors.white),
                              if (subtitle != null)
                                AppText(
                                  subtitle!,
                                  size: TextSizes.small,
                                  color: section.paleText,
                                ),
                            ],
                          ),
                        ),
                        for (final a in actions) ...[
                          const SizedBox(width: 8),
                          a,
                        ],
                      ],
                    ),
                    if (hero != null) ...[const SizedBox(height: 12), hero!],
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: c.sheet,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(kRadiusSheetTop),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(kRadiusSheetTop),
                  ),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
