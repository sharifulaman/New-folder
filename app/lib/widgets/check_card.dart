import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// One answer button on a [CheckCard].
class CheckAnswerChip extends StatelessWidget {
  const CheckAnswerChip({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.sheet,
        borderRadius: BorderRadius.circular(kRadiusButton),
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadiusButton),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: kTouchMin + 8),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            child: AppText(label, size: TextSizes.body, weight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

/// A card on Please check: amount, when, a question and quick answers.
class CheckCard extends StatelessWidget {
  const CheckCard({
    super.key,
    required this.amount,
    required this.when,
    required this.question,
    required this.answers,
    this.detail,
  });

  final String amount;
  final String when;
  final String question;
  final String? detail;
  final List<CheckAnswerChip> answers;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(kPagePadding, 0, kPagePadding, 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: c.raised, borderRadius: BorderRadius.circular(kRadiusScreenCard)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: AppText(amount, size: TextSizes.bigAmount, weight: FontWeight.w700, maxLines: 1)),
          const SizedBox(width: 8),
          Flexible(child: AppText.small(when, align: TextAlign.end)),
        ]),
        const SizedBox(height: 8),
        AppText.body(question, maxLines: 4),
        if (detail != null) ...[
          const SizedBox(height: 8),
          AppText.small(detail!, maxLines: 4),
        ],
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: answers),
      ]),
    );
  }
}
