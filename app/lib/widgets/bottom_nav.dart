import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// Bottom menu: Today · Reports · + · Accounts · Goals. Each icon uses its section colour.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.index,
    required this.onTab,
    required this.onAdd,
  });

  /// 0 Today, 1 Reports, 2 Accounts, 3 Goals
  final int index;
  final ValueChanged<int> onTab;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget item(int i, IconData icon, String label, Section s) {
      final on = index == i;
      final color = on ? c.sectionAccent(s) : c.subText;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: label,
          child: InkWell(
            onTap: () => onTab(i),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 26, color: color),
                const SizedBox(height: 4),
                AppText(
                  label,
                  size: TextSizes.smallest,
                  weight: FontWeight.w600,
                  color: color,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: kBottomNavHeight + MediaQuery.paddingOf(context).bottom,
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: c.sheet,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          item(0, Icons.home_outlined, 'Today', Section.today),
          item(1, Icons.bar_chart_rounded, 'Reports', Section.reports),
          Expanded(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -14),
                child: Semantics(
                  button: true,
                  label: 'Add entry',
                  child: Material(
                    color: kYellow,
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: onAdd,
                      child: const SizedBox(
                        width: 60,
                        height: 60,
                        child: Icon(Icons.add, size: 34, color: kInk),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          item(
            2,
            Icons.account_balance_wallet_outlined,
            'Accounts',
            Section.accounts,
          ),
          item(3, Icons.flag_outlined, 'Goals', Section.goals),
        ],
      ),
    );
  }
}
