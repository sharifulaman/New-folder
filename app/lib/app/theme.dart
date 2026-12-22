import 'package:flutter/material.dart';

import '../data/settings.dart';
import 'tokens.dart';

/// Surface colours for light, dark and black. Read with `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.isBlack,
    required this.page,
    required this.sheet,
    required this.raised,
    required this.control,
    required this.selected,
    required this.line,
    required this.text,
    required this.subText,
  });

  final bool isBlack;
  final Color page, sheet, raised, control, selected, line, text, subText;

  static const light = AppColors(
    isBlack: false,
    page: Color(0xFFFFFFFF), sheet: Color(0xFFFFFFFF), raised: Color(0xFFF3F5FA),
    control: Color(0xFFEDF0F7), selected: Color(0xFFFFFFFF), line: Color(0xFFD9DFEC),
    text: Color(0xFF0E1630), subText: Color(0xFF5A6379),
  );
  static const dark = AppColors(
    isBlack: false,
    page: Color(0xFF0B1020), sheet: Color(0xFF161D33), raised: Color(0xFF1F2945),
    control: Color(0xFF1F2945), selected: Color(0xFF3A4770), line: Color(0xFF2C3859),
    text: Color(0xFFF2F5FF), subText: Color(0xFFA9B4D0),
  );
  static const black = AppColors(
    isBlack: true,
    page: Color(0xFF000000), sheet: Color(0xFF0D0D0F), raised: Color(0xFF1A1A1E),
    control: Color(0xFF1A1A1E), selected: Color(0xFF3D3D45), line: Color(0xFF2B2B30),
    text: Color(0xFFFFFFFF), subText: Color(0xFFB6B6BE),
  );

  /// Colour of a section's top area. Black mode makes it black.
  Color sectionTop(Section s) => isBlack ? Colors.black : s.main;

  /// Section colour used for text and icons on the page surface.
  Color sectionAccent(Section s) =>
      (this == light) ? s.main : s.accentOnDark;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

AppColors paletteFor(Look look, Brightness platform) => switch (look) {
      Look.light => AppColors.light,
      Look.dark => AppColors.dark,
      Look.black => AppColors.black,
      Look.auto => platform == Brightness.dark ? AppColors.dark : AppColors.light,
    };

ThemeData buildTheme(AppColors c) {
  final brightness = c == AppColors.light ? Brightness.light : Brightness.dark;
  final base = ThemeData(brightness: brightness, fontFamily: kFontFamily, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: c.page,
    canvasColor: c.sheet,
    colorScheme: base.colorScheme.copyWith(
      primary: Section.today.main,
      surface: c.sheet,
      onSurface: c.text,
    ),
    textTheme: base.textTheme.apply(bodyColor: c.text, displayColor: c.text, fontFamily: kFontFamily),
    dividerColor: c.line,
    splashFactory: NoSplash.splashFactory,
    extensions: [c],
  );
}
