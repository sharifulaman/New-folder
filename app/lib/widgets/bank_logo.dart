import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../data/banks.dart';
import 'app_text.dart';

/// Bank or wallet logo on a white tile. No logo? Coloured letters. Null bank means Cash.
class BankLogo extends StatelessWidget {
  const BankLogo(this.bank, {super.key, this.size = 48});
  final Bank? bank;
  final double size;

  @override
  Widget build(BuildContext context) {
    final b = bank;
    Widget inner;
    if (b == null) {
      inner = Icon(Icons.payments_outlined, size: size * 0.55, color: const Color(0xFF0B5F52));
    } else if (b.logo != null) {
      inner = Padding(
        padding: const EdgeInsets.all(4),
        child: Image.asset(b.logo!, fit: BoxFit.contain, errorBuilder: (_, __, ___) => _letters(b)),
      );
    } else {
      inner = _letters(b);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kRadiusIconTile),
        border: Border.all(color: const Color(0xFFD9DFEC)),
      ),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }

  Widget _letters(Bank b) => Center(
        child: AppText(b.letters, size: 14, weight: FontWeight.w700, color: b.badgeColor, maxLines: 1),
      );
}
