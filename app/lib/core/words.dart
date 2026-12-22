import 'package:flutter/widgets.dart';

import 'bangla_words.dart';

/// Bangla everywhere. Screens write English; [AppText] shows the Bangla from [banglaWords] when the app is in Bangla.
/// Words with numbers use the patterns in [banglaPatterns]. A word with no Bangla yet is shown in English.

class AppLanguage extends InheritedWidget {
  const AppLanguage({super.key, required this.bangla, required super.child});
  final bool bangla;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppLanguage>()?.bangla ?? false;

  @override
  bool updateShouldNotify(AppLanguage old) => old.bangla != bangla;
}

/// The Bangla for [en], or [en] itself when there is none.
String toBangla(String en) {
  final direct = banglaWords[en];
  if (direct != null) return direct;
  for (final p in banglaPatterns) {
    final m = p.$1.firstMatch(en);
    if (m != null && m.start == 0 && m.end == en.length) return p.$2(m);
  }
  return en;
}

/// Text in the app language.
String tr(BuildContext context, String en) => AppLanguage.of(context) ? toBangla(en) : en;

extension Tr on BuildContext {
  String tr(String en) => AppLanguage.of(this) ? toBangla(en) : en;
  bool get bangla => AppLanguage.of(this);
}
