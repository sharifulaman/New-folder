import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../core/account_math.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/banks.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// 14 Accounts. Your own money = banks + wallets + cash. Credit cards are not included.
class AccountsPage extends ConsumerWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bangla = ref.watch(settingsStateProvider).bangla;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final entries = ref.watch(allEntriesProvider).value ?? const <Entry>[];
    final banks = {for (final b in ref.watch(banksProvider).value ?? const <Bank>[]) b.id: b};

    bool used(Account a) => entries.any((e) => e.accountId == a.id || e.toAccountId == a.id);
    final own = accounts.where((a) => a.kind != AccountKind.credit && (a.bankId != 'unknown' || used(a))).toList()
      ..sort((a, b) => (a.kind == AccountKind.cash ? 1 : 0).compareTo(b.kind == AccountKind.cash ? 1 : 0));
    final cards = accounts.where((a) => a.kind == AccountKind.credit).toList();

    int? balanceOf(Account a) => a.kind == AccountKind.cash ? cashBalance(entries, a.id) : a.balance;
    final total = own.fold<int>(0, (s, a) => s + (balanceOf(a) ?? 0));

    String sub(Account a) {
      if (a.kind == AccountKind.cash) return 'counted from your entries';
      final digits = a.last4 == null ? '' : '··${a.last4}';
      final upd = a.balanceAt == null ? 'no balance yet' : 'updated ${updatedLabel(a.balanceAt!)}';
      return digits.isEmpty ? upd : '$digits · $upd';
    }

    String nameOf(Account a) => a.kind == AccountKind.cash
        ? 'Cash in hand'
        : a.bankId == 'unknown'
            ? 'Unknown bank'
            : banks[a.bankId]?.name ?? a.bankId;

    return SectionPage(
      section: Section.accounts,
      title: bangla ? 'অ্যাকাউন্ট' : 'Accounts',
      actions: [
        RoundIconButton(icon: Icons.add, label: 'Add account', onPressed: () => context.push('/choose-accounts')),
      ],
      hero: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppText('Your own money', size: TextSizes.body, color: Section.accounts.paleText),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: AppText('${bangla ? '৳' : 'Tk'} ${formatWhole(total, bangla: bangla)}', size: 46, weight: FontWeight.w700, color: Colors.white),
        ),
      ]),
      child: ListView(padding: const EdgeInsets.only(top: 12, bottom: 24), children: [
        for (final a in own)
          AccountRow(
            bank: banks[a.bankId],
            name: nameOf(a),
            subtitle: sub(a),
            balance: balanceOf(a),
            cash: a.kind == AccountKind.cash,
            bangla: bangla,
            onTap: a.kind == AccountKind.cash ? null : () => showAccountEditSheet(context, a, nameOf(a)),
          ),
        for (final a in cards)
          CreditCardBox(
            bank: banks[a.bankId],
            name: '${nameOf(a)} credit card',
            owed: creditOwed(entries, a),
            limit: a.creditLimit,
            bangla: bangla,
            onTap: () => showAccountEditSheet(context, a, nameOf(a)),
          ),
        DarkBannerButton(icon: Icons.shield_outlined, label: 'Open card vault', onPressed: () => context.push('/vault')),
      ]),
    );
  }
}
