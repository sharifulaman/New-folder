import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../core/money_rules.dart';

/// The wallet on Today: one note for every Tk 200 left, coins for the rest.
class WalletPicture extends StatelessWidget {
  const WalletPicture({super.key, required this.leftPaisa, this.width = 190});
  final int leftPaisa;
  final double width;

  @override
  Widget build(BuildContext context) {
    final w = walletContents(leftPaisa);
    return Semantics(
      label: 'Wallet picture',
      child: SizedBox(
        width: width,
        height: width * 0.72,
        child: CustomPaint(painter: _WalletPainter(notes: w.notes, coins: w.coins)),
      ),
    );
  }
}

class _WalletPainter extends CustomPainter {
  _WalletPainter({required this.notes, required this.coins});
  final int notes;
  final int coins;

  static const _navy = Color(0xFF101A33);
  static const _noteGreen = Color(0xFF7CF2B4);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final outline = Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 3;

    // Notes peek out of the top. At most 3 are drawn, so it never looks messy.
    final shown = notes.clamp(0, 3);
    for (var i = shown - 1; i >= 0; i--) {
      final dy = h * 0.04 + i * h * 0.07;
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * (0.06 + i * 0.03), dy, w * 0.78, h * 0.45), const Radius.circular(10));
      canvas.drawRRect(r, Paint()..color = i == 0 ? _noteGreen : const Color(0xFFE5FFF0));
      canvas.drawRRect(r, Paint()..color = _navy..style = PaintingStyle.stroke..strokeWidth = 2);
      if (i == 0) {
        final tp = TextPainter(
          text: const TextSpan(text: '৳200', style: TextStyle(fontFamily: kFontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: _navy)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(r.left + 10, r.top + 6));
      }
    }

    // Wallet body.
    final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, h * 0.30, w * 0.86, h * 0.66), const Radius.circular(18));
    canvas.drawRRect(body, Paint()..color = _navy);
    canvas.drawRRect(body, outline);
    final dash = Paint()..color = const Color(0xFF8FA0D8)..strokeWidth = 2;
    for (final y in [h * 0.40, h * 0.86]) {
      for (var x = 12.0; x < w * 0.78; x += 14) {
        canvas.drawLine(Offset(x, y), Offset(x + 7, y), dash);
      }
    }

    // Clasp.
    final clasp = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.62, h * 0.52, w * 0.30, h * 0.26), const Radius.circular(14));
    canvas.drawRRect(clasp, Paint()..color = const Color(0xFF34406A));
    canvas.drawCircle(Offset(w * 0.69, h * 0.65), 8, Paint()..color = kYellow);

    // Coins stack on the clasp side, up to 4 high.
    final stack = (coins / 2).ceil().clamp(0, 4);
    for (var i = 0; i < stack; i++) {
      final cy = h * 0.90 - i * 9;
      final oval = Rect.fromCenter(center: Offset(w * 0.80, cy), width: w * 0.34, height: 22);
      canvas.drawOval(oval, Paint()..color = const Color(0xFFD9A400));
      canvas.drawOval(oval.translate(0, -4), Paint()..color = kYellow);
      canvas.drawOval(oval.translate(0, -4), Paint()..color = _navy..style = PaintingStyle.stroke..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_WalletPainter old) => old.notes != notes || old.coins != coins;
}
