import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import '../core/money.dart';
import '../data/banks.dart';
import 'app_text.dart';
import 'bank_logo.dart';

/// Credit card: how much you owe and how much of the limit is left.
class CreditCardBox extends StatelessWidget {
  const CreditCardBox({super.key, required this.bank, required this.name, required this.owed, required this.limit, this.onTap, this.bangla = false});
  final Bank? bank;
  final String name;
  final int owed;

  /// Null = limit not set yet.
  final int? limit;
  final VoidCallback? onTap;
  final bool bangla;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final left = limit == null ? null : limit! - owed;
    final used = limit == null || limit == 0 ? 0.0 : (owed / limit!).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 0),
      child: Material(
        color: c.raised,
        borderRadius: BorderRadius.circular(kRadiusScreenCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadiusScreenCard),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Row(children: [
                BankLogo(bank, wide: true, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    AppText.name(name),
                    AppText.small(limit == null
                        ? 'Tap to set the limit'
                        : 'Tk ${formatWhole(left!, bangla: bangla)} of ${formatWhole(limit!, bangla: bangla)} left'),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const AppText.small('You owe'),
                  AppText(formatWhole(owed, bangla: bangla), size: TextSizes.sectionTitle + 4, weight: FontWeight.w700),
                ]),
              ]),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 10,
                  child: LayoutBuilder(
                    builder: (_, box) => Stack(children: [
                      Container(color: c.line),
                      Container(width: box.maxWidth * used, color: c.sectionAccent(Section.accounts)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
