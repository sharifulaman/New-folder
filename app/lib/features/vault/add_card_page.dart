import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/card_format.dart';
import '../../core/money.dart';
import '../../data/banks.dart';
import '../../data/card_repository.dart';
import '../../data/providers.dart';
import '../../vault/platform_guards.dart';
import '../../vault/vault_lock.dart';
import '../../widgets/widgets.dart';

/// Add a card to the vault. There is no CVV, PIN or OTP box here, and there never will be.
class AddCardPage extends ConsumerStatefulWidget {
  const AddCardPage({super.key});

  @override
  ConsumerState<AddCardPage> createState() => _AddCardPageState();
}

class _AddCardPageState extends ConsumerState<AddCardPage> {
  static const _networks = ['Visa', 'Mastercard', 'Amex', 'UnionPay', 'Other'];

  Bank? _bank;
  String _type = 'credit';
  int _network = 0;
  final _number = TextEditingController();
  final _name = TextEditingController();
  final _expiry = TextEditingController();
  final _limit = TextEditingController();
  final _bill = TextEditingController();
  final _pay = TextEditingController();
  final _helpline = TextEditingController();
  late final _security = ref.read(screenSecurityProvider);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _security.setSecure(true);
    _name.text = ref.read(settingsProvider).userName;
  }

  @override
  void dispose() {
    _security.setSecure(false);
    for (final c in [_number, _name, _expiry, _limit, _bill, _pay, _helpline]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _day(TextEditingController c) {
    final d = int.tryParse(c.text.trim());
    return d != null && d >= 1 && d <= 31 ? d : null;
  }

  String? get _problem {
    if (_bank == null) return 'Choose the bank.';
    if (!validCardNumber(_number.text)) return 'The card number should have 12 to 19 digits.';
    if (_name.text.trim().isEmpty) return 'Write the name on the card.';
    if (normalizeExpiry(_expiry.text) == null) return 'Expiry should look like 09/29.';
    return null;
  }

  Future<void> _save() async {
    final bad = _problem;
    if (bad != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(bad)));
      return;
    }
    setState(() => _saving = true);
    final credit = _type == 'credit';
    await ref.read(cardRepositoryProvider).add(CardInput(
          bankId: _bank!.id,
          type: _type,
          network: _networks[_network],
          number: _number.text,
          nameOnCard: _name.text.trim(),
          expiry: normalizeExpiry(_expiry.text)!,
          billDay: credit ? _day(_bill) : null,
          payDay: credit ? _day(_pay) : null,
          limit: credit && _limit.text.trim().isNotEmpty ? parsePaisa(_limit.text) : null,
          helpline: _helpline.text.trim().isEmpty ? null : _helpline.text.trim(),
        ));
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    // If the vault closes (30 seconds, or you left the app), this page closes too.
    ref.listen(vaultLockProvider, (_, open) {
      if (!open && mounted) context.pop();
    });
    final c = context.colors;
    final banks = [for (final b in ref.watch(banksProvider).value ?? const <Bank>[]) if (!b.isWallet) b];
    final credit = _type == 'credit';
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Add a card'),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              const SizedBox(height: 8),
              ChoiceTiles<String>(
                items: const [ChoiceItem('credit', 'Credit', Icons.credit_card), ChoiceItem('debit', 'Debit', Icons.account_balance_outlined)],
                selected: _type,
                onSelect: (v) => setState(() => _type = v),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPagePadding, 16, kPagePadding, 0),
                child: Material(
                  color: c.raised,
                  borderRadius: BorderRadius.circular(kRadiusCard),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(kRadiusCard),
                    onTap: () async {
                      final b = await pickBank(context, banks);
                      if (b != null) setState(() => _bank = b);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        BankLogo(_bank),
                        const SizedBox(width: 14),
                        Expanded(child: AppText.name(_bank?.name ?? 'Choose the bank')),
                        const Icon(Icons.chevron_right),
                      ]),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPagePadding, 16, kPagePadding, 8),
                child: const AppText('Card network', size: TextSizes.body, weight: FontWeight.w700),
              ),
              FilterChips(labels: _networks, index: _network, onChanged: (i) => setState(() => _network = i)),
              LabeledField(label: 'Card number', controller: _number, keyboard: TextInputType.number, hint: '1234 5678 9012 3456'),
              LabeledField(label: 'Name on card', controller: _name),
              LabeledField(label: 'Expiry', controller: _expiry, keyboard: TextInputType.datetime, hint: '09/29'),
              if (credit) ...[
                LabeledField(label: 'Credit limit in taka (optional)', controller: _limit, keyboard: TextInputType.number),
                LabeledField(label: 'Bill date, day of the month (optional)', controller: _bill, keyboard: TextInputType.number, hint: '5'),
                LabeledField(label: 'Pay before, day of the month (optional)', controller: _pay, keyboard: TextInputType.number, hint: '20'),
              ],
              LabeledField(label: 'Lost card helpline (optional)', controller: _helpline, keyboard: TextInputType.phone),
              const YellowNote(bold: 'Never kept here:', text: 'CVV, PIN and OTP. This page has no place for them.'),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(kPagePadding),
            child: PrimaryButton(label: 'Save card', onPressed: _saving ? null : _save),
          ),
        ]),
      ),
    );
  }
}
