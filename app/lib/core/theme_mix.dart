import 'dart:math';
import 'dart:ui' show Color;

/// App colours (screen 21). Pure code, no Flutter widgets.
/// A colour is [hue 0-359, darkness 0-100]. [mixColor] is a port of mix() in design/source/Theme.html:
/// it always picks a shade where white text has a contrast of at least 4.5 to 1.

class HueDark {
  const HueDark(this.h, this.k);
  final int h;
  final int k;

  @override
  String toString() => '$h,$k';

  static HueDark? parse(String s) {
    final p = s.split(',');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]), k = int.tryParse(p[1]);
    if (h == null || k == null) return null;
    return HueDark(h.clamp(0, 359), k.clamp(0, 100));
  }

  @override
  bool operator ==(Object o) => o is HueDark && o.h == h && o.k == k;
  @override
  int get hashCode => Object.hash(h, k);
}

List<double> _rgb(double h, double s, double l) => [0, 8, 4].map((n) {
      final q = (n + h / 30) % 12;
      final a = s * min(l, 1 - l);
      return l - a * max(-1, min(min(q - 3, 9 - q), 1));
    }).toList();

double _lum(List<double> rgb) {
  const w = [.2126, .7152, .0722];
  var t = 0.0;
  for (var i = 0; i < 3; i++) {
    final v = rgb[i];
    t += w[i] * (v <= .03928 ? v / 12.92 : pow((v + .055) / 1.055, 2.4));
  }
  return t;
}

/// Same answer as mix([h, k]) in Theme.html.
Color mixColor(HueDark c) {
  final h = c.h.toDouble(), k = c.k.toDouble();
  final s = .82 - k * .0045;
  var l = .62;
  while (1.05 / (_lum(_rgb(h, s, l)) + .05) < 4.8) {
    l -= .01;
  }
  final out = _rgb(h, s, l * (1 - k * .0072));
  int b(double v) => (v * 255).round().clamp(0, 255);
  return Color.fromARGB(255, b(out[0]), b(out[1]), b(out[2]));
}

/// White on [c]: contrast ratio.
double contrastWithWhite(Color c) {
  double ch(double v) => v <= .03928 ? v / 12.92 : pow((v + .055) / 1.055, 2.4).toDouble();
  final l = .2126 * ch(c.r) + .7152 * ch(c.g) + .0722 * ch(c.b);
  return 1.05 / (l + .05);
}

class ReadyTheme {
  const ReadyTheme(this.name, this.nameBn, this.colours);
  final String name;
  final String nameBn;

  /// Today, Reports, Accounts, Goals.
  final List<HueDark> colours;
}

const readyThemes = [
  ReadyTheme('Colourful', 'রঙিন', [HueDark(258, 14), HueDark(163, 12), HueDark(333, 12), HueDark(18, 8)]),
  ReadyTheme('Ocean', 'সাগর', [HueDark(205, 20), HueDark(186, 10), HueDark(226, 20), HueDark(170, 30)]),
  ReadyTheme('Sunset', 'সন্ধ্যা', [HueDark(345, 10), HueDark(18, 5), HueDark(300, 35), HueDark(38, 10)]),
  ReadyTheme('Forest', 'বন', [HueDark(150, 35), HueDark(95, 20), HueDark(175, 45), HueDark(45, 30)]),
  ReadyTheme('Night', 'রাত', [HueDark(228, 100), HueDark(258, 85), HueDark(205, 90), HueDark(330, 88)]),
];

/// The quick colour dots under "Your own colour".
const colourDots = [
  ('Red', HueDark(0, 8)),
  ('Orange', HueDark(18, 8)),
  ('Green', HueDark(150, 15)),
  ('Teal', HueDark(186, 10)),
  ('Blue', HueDark(215, 10)),
  ('Purple', HueDark(258, 14)),
  ('Black', HueDark(228, 100)),
];

/// The other shades a section needs, made from its main colour.
class SectionShades {
  SectionShades(this.main)
      : dark = Color.lerp(main, const Color(0xFF000000), 0.27)!,
        lift = Color.lerp(main, const Color(0xFFFFFFFF), 0.12)!,
        paleText = Color.lerp(main, const Color(0xFFFFFFFF), 0.86)!,
        tint = Color.lerp(main, const Color(0xFFFFFFFF), 0.91)!,
        accentOnDark = Color.lerp(main, const Color(0xFFFFFFFF), 0.5)!;
  final Color main, dark, lift, paleText, tint, accentOnDark;
}

/// "258,14;163,12;333,12;18,8" <-> four colours. Empty or broken text means the default design colours.
List<HueDark>? parseThemeColours(String s) {
  final parts = s.split(';').map(HueDark.parse).toList();
  if (parts.length != 4 || parts.any((p) => p == null)) return null;
  return parts.cast<HueDark>();
}

String themeColoursText(List<HueDark> c) => c.join(';');
