import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// A goal that comes next ("Headphones 4,500 / Next, 6 days after the phone").
class GoalTile extends StatelessWidget {
  const GoalTile({super.key, required this.icon, required this.title, required this.text, required this.amount, this.onTap});
  final IconData icon;
  final String title;
  final String text;
  final String amount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lightMode = c == AppColors.light;
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 0),
      child: Material(
        color: lightMode ? const Color(0xFFEFEAFF) : c.raised,
        borderRadius: BorderRadius.circular(kRadiusCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadiusCard),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: const Color(0xFF6B47D1), borderRadius: BorderRadius.circular(kRadiusIconTile)),
                child: Icon(icon, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AppText.name(title),
                  AppText.small(text, maxLines: 2),
                ]),
              ),
              AppText(amount, size: TextSizes.sectionTitle, weight: FontWeight.w700),
            ]),
          ),
        ),
      ),
    );
  }
}
