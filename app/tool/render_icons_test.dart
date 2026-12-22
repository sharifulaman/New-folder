// Makes the Android launcher pictures for the 56 app icons (8 pictures x 7 backgrounds).
// Run:  flutter test tool/render_icons_test.dart
// Then: python tool/make_icon_aliases.py
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:ui' show Canvas, Paint, RRect, Radius, Rect;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

const res = 'android/app/src/main/res';

Color hex(String h) => Color(int.parse(h.substring(1), radix: 16) | 0xFF000000);

/// [art] = how much of the square the picture fills, centred.
Future<ui.Image> draw(PictureInfo pic, int px, {Color? background, double radius = 0, double art = 1}) {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  if (background != null) {
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, px.toDouble(), px.toDouble()), Radius.circular(radius)),
        Paint()..color = background);
  }
  final side = px * art;
  canvas.translate((px - side) / 2, (px - side) / 2);
  canvas.scale(side / pic.size.width, side / pic.size.height);
  canvas.drawPicture(pic.picture);
  return rec.endRecording().toImage(px, px);
}

Future<void> save(ui.Image img, String path) async {
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('render launcher icons', () async {
    final spec = jsonDecode(File('assets/icons/icons.json').readAsStringSync()) as Map<String, dynamic>;
    final backgrounds = (spec['backgrounds'] as Map<String, dynamic>).cast<String, String>();
    for (final p in (spec['pictures'] as List).cast<Map<String, dynamic>>()) {
      final id = p['id'] as String;
      final svg = File('assets/icons/$id.svg').readAsStringSync();
      final pic = await vg.loadPicture(SvgStringLoader(svg), null);
      // Adaptive icon front layer: 108dp at xxxhdpi = 432 px. Android only shows the middle 66dp for sure
      // (circle, squircle or splash mask), so the picture is shrunk into that safe zone.
      await save(await draw(pic, 432, art: 0.62), '$res/drawable-xxxhdpi/ic_fg_$id.png');
      // Old phones (before Android 8): a finished square picture per background.
      for (final b in backgrounds.entries) {
        await save(await draw(pic, 192, background: hex(b.value), radius: 40, art: 0.8), '$res/mipmap-xxxhdpi/ic_${id}_${b.key}.png');
      }
      pic.picture.dispose();
    }
  });
}
