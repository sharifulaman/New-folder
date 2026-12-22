import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import '../data/banks.dart';
import '../data/database.dart';
import '../data/providers.dart';
import 'app_text.dart';
import 'bank_logo.dart';

/// Bottom sheet to choose an account. Returns the chosen account, or null if closed.
Future<Account?> pickAccount(BuildContext context, {int? selectedId, String title = 'Choose account'}) {
  return showModalBottomSheet<Account>(
    context: context,
    backgroundColor: context.colors.sheet,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusSheetTop))),
    builder: (_) => _AccountSheet(title: title, selectedId: selectedId),
  );
}

class _AccountSheet extends ConsumerWidget {
  const _AccountSheet({required this.title, required this.selectedId});
  final String title;
  final int? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final banks = {for (final b in ref.watch(banksProvider).value ?? const <Bank>[]) b.id: b};
    final name = ref.watch(accountNameProvider);
    final c = context.colors;
    return SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPagePadding, 20, kPagePadding, 8),
          child: Align(alignment: Alignment.centerLeft, child: AppText.section(title)),
        ),
        Flexible(
          child: ListView(shrinkWrap: true, children: [
            for (final a in accounts)
              ListTile(
                minTileHeight: 60,
                leading: BankLogo(banks[a.bankId]),
                title: AppText.name(name(a.id)),
                trailing: a.id == selectedId ? Icon(Icons.check_circle, color: c.sectionAccent(Section.today)) : null,
                onTap: () => Navigator.pop(context, a),
              ),
          ]),
        ),
      ]),
    );
  }
}
