import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import '../core/money.dart';
import '../data/database.dart';
import '../data/providers.dart';
import 'app_text.dart';
import 'primary_button.dart';

/// Edit an account: its balance, or make it a credit card with a limit.
Future<void> showAccountEditSheet(BuildContext context, Account account, String name) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.sheet,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusSheetTop))),
    builder: (_) => _EditSheet(account: account, name: name),
  );
}

class _EditSheet extends ConsumerStatefulWidget {
  const _EditSheet({required this.account, required this.name});
  final Account account;
  final String name;

  @override
  ConsumerState<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends ConsumerState<_EditSheet> {
  late bool _credit = widget.account.kind == AccountKind.credit;
  late final _balance = TextEditingController(text: _fmt(widget.account.balance));
  late final _limit = TextEditingController(text: _fmt(widget.account.creditLimit));

  static String _fmt(int? paisa) => paisa == null ? '' : formatNumber(paisa).replaceAll(',', '');

  @override
  void dispose() {
    _balance.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final a = widget.account;
    final balance = _balance.text.trim().isEmpty ? null : parsePaisa(_balance.text);
    final limit = _limit.text.trim().isEmpty ? null : parsePaisa(_limit.text);
    final wallet = a.kind == AccountKind.wallet;
    await ref.read(accountRepositoryProvider).edit(
          a.id,
          balance: balance,
          kind: _credit ? AccountKind.credit : (wallet ? AccountKind.wallet : AccountKind.bank),
          creditLimit: limit,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final canBeCredit = widget.account.kind != AccountKind.wallet;
    return Padding(
      padding: EdgeInsets.fromLTRB(kPagePadding, 24, kPagePadding, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          AppText.title(widget.name),
          const SizedBox(height: 16),
          if (canBeCredit)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const AppText.name('This is a credit card'),
              value: _credit,
              onChanged: (v) => setState(() => _credit = v),
            ),
          TextField(
            controller: _balance,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: _credit ? 'Already owed before Takzo (Tk)' : 'Balance (Tk)',
              helperText: _credit ? null : 'Bank SMS update this by themselves. Leave empty if unknown.',
              helperMaxLines: 2,
            ),
          ),
          if (_credit) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _limit,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Credit limit (Tk)'),
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(label: 'Save', section: Section.accounts, onPressed: _save),
        ]),
      ),
    );
  }
}
