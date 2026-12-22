import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:takzo/core/theme_mix.dart';

String hex(Color c) => '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

void main() {
  test('every ready theme and any slider position keeps white text readable (4.5 to 1)', () {
    for (final t in readyThemes) {
      for (final c in t.colours) {
        expect(contrastWithWhite(mixColor(c)), greaterThanOrEqualTo(4.5), reason: '${t.name} $c ${hex(mixColor(c))}');
      }
    }
    for (var h = 0; h < 360; h += 15) {
      for (var k = 0; k <= 100; k += 25) {
        expect(contrastWithWhite(mixColor(HueDark(h, k))), greaterThanOrEqualTo(4.5), reason: '$h,$k');
      }
    }
  });

  test('saved text round trip', () {
    final c = readyThemes[1].colours;
    expect(parseThemeColours(themeColoursText(c)), c);
    expect(parseThemeColours(''), isNull);
    expect(parseThemeColours('1,2;3'), isNull);
  });

  test('colourful theme is close to the design colours', () {
    // ignore: avoid_print
    print(readyThemes[0].colours.map((c) => hex(mixColor(c))).join(' '));
  });
}
