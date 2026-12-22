import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/categories.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../widgets/widgets.dart';

/// What the user can change on one heard entry before saving.
class SpokenDraft {
  SpokenDraft({
    required this.kind,
    required this.amount,
    required this.category,
    required this.accountName,
    required this.title,
    required this.at,
    this.accountId,
    this.toCash = false,
  });
  EntryKind kind;
  int amount;
  Category category;
  String title;
  DateTime at;

  /// Chosen by hand, or found among the user's accounts. Null = look up [accountName] when saving.
  int? accountId;
  String accountName;
  bool toCash;
}

enum DraftEdit { amount, account, delete }

/// Bottom sheet: pick another category, or choose to change the amount, account, or remove it.
Future<DraftEdit?> editSpokenDraft(BuildContext context, SpokenDraft d, {required bool bangla}) {
  return showModalBottomSheet<DraftEdit>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.sheet,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusSheetTop))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
              child: Align(alignment: Alignment.centerLeft, child: AppText.section('Change this entry')),
            ),
            const SizedBox(height: 12),
            if (d.kind == EntryKind.expense)
              CategoryGrid(
                selected: d.category,
                bangla: bangla,
                onSelect: (cat) => setSheet(() => d.category = cat),
              ),
            const SizedBox(height: 12),
            ListTile(
              title: const AppText.name('Amount'),
              trailing: AppText.name('Tk ${formatNumber(d.amount, bangla: bangla)}'),
              onTap: () => Navigator.pop(ctx, DraftEdit.amount),
            ),
            ListTile(
              title: const AppText.name('Account'),
              trailing: AppText.name(d.accountName),
              onTap: () => Navigator.pop(ctx, DraftEdit.account),
            ),
            ListTile(
              title: const AppText.name('Remove this entry', color: kDangerText),
              leading: const Icon(Icons.delete_outline, color: kDangerText),
              onTap: () => Navigator.pop(ctx, DraftEdit.delete),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 0),
              child: PrimaryButton(label: 'Done', onPressed: () => Navigator.pop(ctx)),
            ),
          ]),
        ),
      ),
    ),
  );
}
