import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import '../data/banks.dart';
import 'app_text.dart';
import 'bank_logo.dart';

/// Bottom sheet to choose a bank from the list in banks.json. Returns the bank, or null if closed.
Future<Bank?> pickBank(BuildContext context, List<Bank> banks, {String title = 'Choose bank'}) {
  return showModalBottomSheet<Bank>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.sheet,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusSheetTop))),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      builder: (_, scroll) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPagePadding, 20, kPagePadding, 8),
          child: Align(alignment: Alignment.centerLeft, child: AppText.section(title)),
        ),
        Expanded(
          child: ListView(controller: scroll, children: [
            for (final b in banks)
              ListTile(
                minTileHeight: 60,
                leading: BankLogo(b),
                title: AppText.name(b.name),
                onTap: () => Navigator.pop(ctx, b),
              ),
          ]),
        ),
      ]),
    ),
  );
}
