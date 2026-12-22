import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';
import 'phone_fill_picture.dart';

/// The big orange card for the goal you are saving for now.
class GoalHeroCard extends StatelessWidget {
  const GoalHeroCard({
    super.key,
    required this.name,
    required this.days,
    required this.message,
    required this.savedText,
    required this.priceText,
    required this.percent,
    required this.addLabel,
    required this.onAdd,
    required this.onTap,
  });

  final String name;

  /// Days left. Null shows [message] instead.
  final int? days;
  final String message;
  final String savedText;
  final String priceText;
  final int percent;
  final String addLabel;
  final VoidCallback onAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = c.isBlack ? c.raised : Section.goals.main;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(kRadiusScreenCard),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadiusScreenCard),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    AppText(name, size: TextSizes.sectionTitle, weight: FontWeight.w700, color: Colors.white, maxLines: 2),
                    const SizedBox(height: 8),
                    if (days != null) ...[
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: AppText('$days', size: 92, weight: FontWeight.w700, color: Colors.white),
                      ),
                      const AppText('days left', size: TextSizes.sectionTitle, weight: FontWeight.w600, color: Colors.white),
                    ] else
                      AppText(message, size: TextSizes.body, weight: FontWeight.w600, color: Colors.white, maxLines: 6),
                    const SizedBox(height: 16),
                    AppText(priceText.isEmpty ? '' : savedText, size: 28, weight: FontWeight.w700, color: Colors.white),
                    AppText(priceText, size: TextSizes.small, color: Section.goals.paleText),
                  ]),
                ),
                const SizedBox(width: 8),
                PhoneFillPicture(percent: percent, width: 128),
              ]),
              const SizedBox(height: 16),
              Semantics(
                button: true,
                label: addLabel,
                child: Material(
                  color: kYellow,
                  borderRadius: BorderRadius.circular(kRadiusCard),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(kRadiusCard),
                    onTap: onAdd,
                    child: Container(
                      height: 56,
                      alignment: Alignment.center,
                      child: AppText(addLabel, size: TextSizes.body, weight: FontWeight.w700, color: kInk),
                    ),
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
