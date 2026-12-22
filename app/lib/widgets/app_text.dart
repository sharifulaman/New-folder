import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import '../core/words.dart';

/// All text in the app goes through here, so sizes and weights stay the same everywhere.
class AppText extends StatelessWidget {
  const AppText(
    this.text, {
    super.key,
    required this.size,
    this.weight = FontWeight.w400,
    this.color,
    this.sub = false,
    this.align,
    this.maxLines,
  });

  /// Page title, 24 bold.
  const AppText.title(this.text, {super.key, this.color, this.align, this.maxLines})
      : size = TextSizes.pageTitle, weight = FontWeight.w700, sub = false;

  /// Section title, 18 bold.
  const AppText.section(this.text, {super.key, this.color, this.align, this.maxLines})
      : size = TextSizes.sectionTitle, weight = FontWeight.w700, sub = false;

  /// Names in lists, 17 semibold.
  const AppText.name(this.text, {super.key, this.color, this.align, this.maxLines = 1})
      : size = TextSizes.body, weight = FontWeight.w600, sub = false;

  /// Normal text, 17.
  const AppText.body(this.text, {super.key, this.color, this.align, this.maxLines})
      : size = TextSizes.body, weight = FontWeight.w400, sub = false;

  /// Small grey text, 15.
  const AppText.small(this.text, {super.key, this.color, this.align, this.maxLines = 1})
      : size = TextSizes.small, weight = FontWeight.w400, sub = true;

  /// Smallest grey text, 14.
  const AppText.smallest(this.text, {super.key, this.color, this.align, this.maxLines = 1})
      : size = TextSizes.smallest, weight = FontWeight.w400, sub = true;

  final String text;
  final double size;
  final FontWeight weight;
  final Color? color;
  final bool sub;
  final TextAlign? align;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text(
      AppLanguage.of(context) ? toBangla(text) : text,
      textAlign: align,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: kFontFamily,
        fontSize: size,
        fontWeight: weight,
        height: 1.25,
        color: color ?? (sub ? c.subText : c.text),
      ),
    );
  }
}

/// "App colours অ্যাপের রঙ": an English title with its Bangla beside it, smaller and lighter.
/// In Bangla mode only the Bangla is shown.
class TitleWithBangla extends StatelessWidget {
  const TitleWithBangla(this.en, this.bn, {super.key, this.small = false, this.color, this.size});
  final String en;
  final String bn;
  final bool small;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final big = size ?? (small ? TextSizes.body : TextSizes.sectionTitle);
    final main = color ?? c.text;
    final style = TextStyle(fontFamily: kFontFamily, fontSize: big, fontWeight: small ? FontWeight.w600 : FontWeight.w700, color: main, height: 1.25);
    if (AppLanguage.of(context)) return Text(bn, style: style, maxLines: 2, overflow: TextOverflow.ellipsis);
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: en),
        TextSpan(
          text: '  $bn',
          style: TextStyle(fontSize: big * 0.8, fontWeight: FontWeight.w400, color: color == null ? c.subText : main.withValues(alpha: 0.7)),
        ),
      ]),
      style: style,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
