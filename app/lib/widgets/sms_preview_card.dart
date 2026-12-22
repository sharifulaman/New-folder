import 'package:flutter/material.dart';

import '../app/tokens.dart';
import 'app_text.dart';

/// Purple card with a sample bank SMS and the parts Takzo reads highlighted.
class SmsPreviewCard extends StatelessWidget {
  const SmsPreviewCard({super.key});

  Widget _mark(String text, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: AppText(text, size: TextSizes.body, weight: FontWeight.w700, color: kInk),
      );

  @override
  Widget build(BuildContext context) {
    const plain = TextStyle(fontFamily: kFontFamily, fontSize: TextSizes.body, color: kInk, height: 1.9);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
      decoration: BoxDecoration(color: Section.today.main, borderRadius: BorderRadius.circular(kRadiusScreenCard)),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(kRadiusCard)),
          child: Text.rich(
            TextSpan(style: plain, children: [
              const TextSpan(text: 'You have transacted '),
              WidgetSpan(alignment: PlaceholderAlignment.middle, child: _mark('BDT 640.00', kYellow)),
              const TextSpan(text: ' at '),
              WidgetSpan(alignment: PlaceholderAlignment.middle, child: _mark('SHWAPNO', const Color(0xFFCFE3FF))),
              const TextSpan(text: ' using Card# '),
              WidgetSpan(alignment: PlaceholderAlignment.middle, child: _mark('*8890', const Color(0xFFD5F0DF))),
            ]),
          ),
        ),
        const SizedBox(height: 20),
        Container(height: 4, decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(2))),
      ]),
    );
  }
}
