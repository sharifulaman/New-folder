import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../core/money_rules.dart';
import 'app_text.dart';

/// Label under the big number: You are fine / Spend carefully / Over your limit.
class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key, this.bangla = false});
  final LimitStatus status;
  final bool bangla;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, en, bn) = switch (status) {
      LimitStatus.fine => (kMint, const Color(0xFF064A37), 'You are fine', 'ঠিক আছে'),
      LimitStatus.careful => (kYellow, kInk, 'Spend carefully', 'সাবধানে খরচ করুন'),
      LimitStatus.over => (const Color(0xFFFF8A8A), const Color(0xFF5E0B0B), 'Over your limit', 'সীমা পার হয়ে গেছে'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(30)),
      child: AppText(bangla ? bn : en, size: TextSizes.small, weight: FontWeight.w700, color: fg),
    );
  }
}
