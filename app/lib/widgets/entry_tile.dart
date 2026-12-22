import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import '../core/categories.dart';
import '../core/dates.dart';
import '../core/money.dart';
import '../data/database.dart';
import 'app_text.dart';
import 'category_icon_tile.dart';

String sourceLabel(EntrySource s) => switch (s) {
      EntrySource.sms => 'from SMS',
      EntrySource.voice => 'by voice',
      EntrySource.typed => 'typed',
      EntrySource.email => 'from email',
    };

/// One row in a list of entries. Used on Today, All entries and Reports.
class EntryTile extends StatelessWidget {
  const EntryTile({super.key, required this.entry, required this.accountName, this.onTap, this.bangla = false});
  final Entry entry;
  final String accountName;
  final VoidCallback? onTap;
  final bool bangla;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cat = Category.fromId(entry.category);
    final lightMode = c == AppColors.light;
    final amountColor = entry.kind == EntryKind.income ? (lightMode ? kPositiveText : kMint) : c.text;
    final sign = entry.kind == EntryKind.income ? '+' : '';
    final shown = entry.amount + (entry.kind == EntryKind.expense ? entry.fee : 0);
    final sub = '${timeLabel(entry.happenedAt)} · $accountName · ${sourceLabel(entry.source)}';
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: kPagePadding, vertical: 8),
          child: Row(children: [
            CategoryIconTile(cat),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AppText.name(entry.title),
                AppText.small(sub),
              ]),
            ),
            const SizedBox(width: 12),
            AppText(
              '$sign${formatNumber(shown, bangla: bangla)}',
              size: TextSizes.sectionTitle,
              weight: FontWeight.w700,
              color: amountColor,
            ),
          ]),
        ),
      ),
    );
  }
}
