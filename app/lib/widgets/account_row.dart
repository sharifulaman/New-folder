import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../core/money.dart';
import '../data/banks.dart';
import 'app_text.dart';
import 'bank_logo.dart';

/// One account on the Accounts page: logo, name, small line, balance.
class AccountRow extends StatelessWidget {
  const AccountRow({super.key, required this.bank, required this.name, required this.subtitle, required this.balance, this.onTap, this.cash = false, this.bangla = false});
  final Bank? bank;
  final String name;
  final String subtitle;

  /// Null = no balance known yet.
  final int? balance;
  final VoidCallback? onTap;
  final bool cash;
  final bool bangla;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: kPagePadding, vertical: 8),
          child: Row(children: [
            if (cash)
              Container(
                width: 48 * 1.4,
                height: 48,
                decoration: BoxDecoration(color: const Color(0xFFFFF3C9), borderRadius: BorderRadius.circular(kRadiusIconTile)),
                child: const Icon(Icons.payments_outlined, color: Color(0xFF7A5600)),
              )
            else
              BankLogo(bank, wide: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AppText.name(name),
                AppText.small(subtitle),
              ]),
            ),
            const SizedBox(width: 8),
            AppText(balance == null ? '—' : formatWhole(balance!, bangla: bangla), size: TextSizes.sectionTitle, weight: FontWeight.w700),
          ]),
        ),
      ),
    );
  }
}
