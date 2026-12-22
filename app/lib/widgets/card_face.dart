import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../core/card_format.dart';
import '../data/banks.dart';
import 'app_text.dart';
import 'bank_logo.dart';

/// A bank card picture: bank logo, number, name, expiry. Credit is purple, debit is green.
/// Shows [shownNumber] when given (after "Show number"), otherwise only the last 4.
class CardFace extends StatelessWidget {
  const CardFace({
    super.key,
    required this.bank,
    required this.isCredit,
    required this.network,
    required this.last4,
    required this.name,
    required this.expiry,
    this.shownNumber,
  });
  final Bank? bank;
  final bool isCredit;
  final String network;
  final String last4;
  final String name;
  final String expiry;
  final String? shownNumber;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.586,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isCredit ? const Color(0xFF5B2BC9) : const Color(0xFF0B7A5E),
          borderRadius: BorderRadius.circular(kRadiusScreenCard - 6),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            BankLogo(bank, size: 40, wide: true),
            const Spacer(),
            AppText(network, size: TextSizes.small, weight: FontWeight.w700, color: Colors.white),
          ]),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              shownNumber == null ? hiddenCardNumber(last4) : groupCardNumber(shownNumber!),
              style: const TextStyle(fontFamily: kFontFamily, fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 2),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: AppText(name.toUpperCase(), size: TextSizes.smallest, weight: FontWeight.w600, color: Colors.white, maxLines: 1)),
            AppText(expiry, size: TextSizes.smallest, weight: FontWeight.w600, color: Colors.white),
          ]),
        ]),
      ),
    );
  }
}
