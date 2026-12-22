import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';
import 'round_icon_button.dart';

/// Top of a normal page: back button and title.
class BackTitleBar extends StatelessWidget {
  const BackTitleBar({super.key, required this.title, this.trailing, this.onBack, this.bangla});

  /// Bangla shown beside the title (smaller).
  final String? bangla;
  final String title;
  final Widget? trailing;

  /// Replaces the default back action (pop, or go to Today).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 8),
      child: Row(children: [
        RoundIconButton(
          icon: Icons.chevron_left,
          label: 'Back',
          background: c.control,
          color: c.text,
          onPressed: onBack ?? () => context.canPop() ? context.pop() : context.go('/today'),
        ),
        const SizedBox(width: 16),
        Expanded(child: bangla == null ? AppText.title(title, maxLines: 1) : TitleWithBangla(title, bangla!, size: TextSizes.pageTitle)),
        if (trailing != null) trailing!,
      ]),
    );
  }
}
