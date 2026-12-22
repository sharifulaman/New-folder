import 'package:flutter/material.dart';

import '../core/theme_mix.dart';

/// Values copied from design/tokens.json. Do not invent new ones.
const kPagePadding = 20.0;
const kTouchMin = 44.0;
const kPrimaryButtonHeight = 56.0;
const kBottomNavHeight = 84.0;
const kIconTile = 44.0;

const kRadiusScreenCard = 30.0;
const kRadiusSheetTop = 28.0;
const kRadiusCard = 22.0;
const kRadiusButton = 18.0;
const kRadiusControl = 16.0;
const kRadiusIconTile = 14.0;

const kYellow = Color(0xFFFFD23F);
const kMint = Color(0xFF7CF2B4);
const kInk = Color(0xFF0E1630);
const kDangerText = Color(0xFFA61B1B);
const kDangerTint = Color(0xFFFFE3E3);
const kPositiveText = Color(0xFF12693A);

const kFontFamily = 'AnekBangla';

/// Font sizes.
class TextSizes {
  static const hero = 92.0;
  static const bigAmount = 46.0;
  static const pageTitle = 24.0;
  static const sectionTitle = 18.0;
  static const body = 17.0;
  static const small = 15.0;
  static const smallest = 14.0;
}

/// The 5 coloured sections of the app. Each has its own colour.
/// The user can change the colour of the first four (screen 21). Settings always stays black.
enum Section {
  today(Color(0xFF5B2BC9), Color(0xFF421C99), Color(0xFF7143DC), Color(0xFFE8DFFF), Color(0xFFEEE8FF), Color(0xFFB79CFF)),
  reports(Color(0xFF0B6B50), Color(0xFF064A37), Color(0xFF18795B), Color(0xFFD3F3E6), Color(0xFFDFF5EC), Color(0xFF5FD3A8)),
  accounts(Color(0xFFB0145A), Color(0xFF7D0B3E), Color(0xFFC92F73), Color(0xFFFFDDE8), Color(0xFFFFE6EE), Color(0xFFFF8FB8)),
  goals(Color(0xFFC2410C), Color(0xFF8A2C06), Color(0xFFD4541F), Color(0xFFFFE6DA), Color(0xFFFFEDE4), Color(0xFFFFA36B)),
  settings(Color(0xFF1B2033), Color(0xFF0A0D18), Color(0xFF363E5C), Color(0xFFDCE1F0), Color(0xFFE6E9F2), Color(0xFFDCE1F0));

  const Section(this._main, this._dark, this._lift, this._paleText, this._tint, this._accentOnDark);
  final Color _main;
  final Color _dark;
  final Color _lift;
  final Color _paleText;
  final Color _tint;
  final Color _accentOnDark;

  SectionShades? get _own => SectionPalette.own[this];

  Color get main => _own?.main ?? _main;
  Color get dark => _own?.dark ?? _dark;
  Color get lift => _own?.lift ?? _lift;
  Color get paleText => _own?.paleText ?? _paleText;
  Color get tint => _own?.tint ?? _tint;
  Color get accentOnDark => _own?.accentOnDark ?? _accentOnDark;

  /// The design colour, ignoring the user's choice.
  Color get designMain => _main;
}

/// The user's own section colours. Empty = the design colours. Set from settings at start and on save.
class SectionPalette {
  static Map<Section, SectionShades> own = {};

  /// [colours] are Today, Reports, Accounts, Goals. Null = back to the design colours.
  static void apply(List<HueDark>? colours) {
    if (colours == null) {
      own = {};
      return;
    }
    own = {
      for (var i = 0; i < 4; i++) Section.values[i]: SectionShades(mixColor(colours[i])),
    };
  }
}
