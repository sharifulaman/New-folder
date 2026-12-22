import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// A label above a text box: "Name", "Price in taka".
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.controller, this.keyboard, this.hint, this.help, this.onChanged, this.obscure = false});

  /// Hides what is typed (passwords).
  final bool obscure;
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboard;
  final String? hint;
  final String? help;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 16, kPagePadding, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppText(label, size: TextSizes.body, weight: FontWeight.w700),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          onChanged: onChanged,
          obscureText: obscure,
          autocorrect: !obscure,
          enableSuggestions: !obscure,
          style: TextStyle(fontFamily: kFontFamily, fontSize: TextSizes.body, color: c.text),
          decoration: InputDecoration(
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(kRadiusCard), borderSide: BorderSide(color: c.line)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(kRadiusCard), borderSide: BorderSide(color: c.text, width: 2)),
          ),
        ),
        if (help != null) Padding(padding: const EdgeInsets.only(top: 6), child: AppText.small(help!, maxLines: 2)),
      ]),
    );
  }
}

/// One choice in a row of picture tiles (goal type). The chosen one is yellow with a dark border.
class ChoiceTiles<T> extends StatelessWidget {
  const ChoiceTiles({super.key, required this.items, required this.selected, required this.onSelect});
  final List<ChoiceItem<T>> items;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
      child: Row(children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              button: true,
              selected: items[i].value == selected,
              label: items[i].label,
              child: GestureDetector(
                onTap: () => onSelect(items[i].value),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: items[i].value == selected ? kYellow : c.raised,
                      borderRadius: BorderRadius.circular(kRadiusScreenCard - 6),
                      border: Border.all(color: items[i].value == selected ? kInk : Colors.transparent, width: 3),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(items[i].icon, size: 28, color: items[i].value == selected ? kInk : c.text),
                      const SizedBox(height: 6),
                      AppText(items[i].label, size: TextSizes.small, weight: FontWeight.w700, color: items[i].value == selected ? kInk : c.text),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

class ChoiceItem<T> {
  const ChoiceItem(this.value, this.label, this.icon);
  final T value;
  final String label;
  final IconData icon;
}

/// Yellow rounded note with a bold first part: "6 days at your usual saving...".
class YellowNote extends StatelessWidget {
  const YellowNote({super.key, this.bold, required this.text});
  final String? bold;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(kPagePadding, 20, kPagePadding, 0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(kRadiusCard)),
          child: Text.rich(
            TextSpan(children: [
              if (bold != null) TextSpan(text: '$bold ', style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: text),
            ]),
            style: const TextStyle(fontFamily: kFontFamily, fontSize: TextSizes.body, color: kInk, height: 1.35),
          ),
        ),
      );
}

/// Big yellow card with one huge number ("60 days until you can buy it").
class BigNumberCard extends StatelessWidget {
  const BigNumberCard({super.key, required this.big, required this.line, this.small});
  final String big;
  final String line;
  final String? small;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          decoration: BoxDecoration(color: kYellow, borderRadius: BorderRadius.circular(kRadiusScreenCard)),
          child: Column(children: [
            FittedBox(fit: BoxFit.scaleDown, child: AppText(big, size: 100, weight: FontWeight.w700, color: kInk)),
            AppText(line, size: TextSizes.sectionTitle + 2, weight: FontWeight.w700, color: kInk, align: TextAlign.center, maxLines: 3),
            if (small != null) AppText(small!, size: TextSizes.body, color: kInk, align: TextAlign.center),
          ]),
        ),
      );
}
