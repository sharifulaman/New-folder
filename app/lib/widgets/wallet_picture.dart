import 'dart:math';

import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../core/money_rules.dart';

/// The wallet on Today: one note for every Tk 200 left, coins for the rest.
/// When money is spent, notes fly out and coins drop (about 5 seconds). Tap it to see it again.
/// Nothing moves when the phone's "Remove animations" is on.
class WalletPicture extends StatefulWidget {
  const WalletPicture({super.key, required this.leftPaisa, this.width = 190});
  final int leftPaisa;
  final double width;

  @override
  State<WalletPicture> createState() => _WalletPictureState();
}

class _WalletPictureState extends State<WalletPicture> with SingleTickerProviderStateMixin {
  late final _play = AnimationController(vsync: this, duration: const Duration(seconds: 5));

  @override
  void didUpdateWidget(WalletPicture old) {
    super.didUpdateWidget(old);
    if (widget.leftPaisa < old.leftPaisa) _start();
  }

  void _start() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _play.forward(from: 0);
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = walletContents(widget.leftPaisa);
    return Semantics(
      label: 'Wallet picture. Tap to play.',
      button: true,
      child: GestureDetector(
        onTap: _start,
        child: SizedBox(
          width: widget.width,
          height: widget.width * 0.72,
          child: AnimatedBuilder(
            animation: _play,
            builder: (_, __) => CustomPaint(
              painter: _WalletPainter(notes: w.notes, coins: w.coins, t: _play.isAnimating ? _play.value : 0),
            ),
          ),
        ),
      ),
    );
  }
}

class _WalletPainter extends CustomPainter {
  _WalletPainter({required this.notes, required this.coins, this.t = 0});
  final int notes;
  final int coins;

  /// 0 = still. 0 to 1 while the spending animation plays.
  final double t;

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

    if (t > 0) _paintSpending(canvas, s);
  }

  /// Notes fly up and out, one after another, then coins drop onto the stack.
  void _paintSpending(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    for (var i = 0; i < 3; i++) {
      final p = ((t - i * 0.12) / 0.45).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final e = Curves.easeOut.transform(p);
      canvas.save();
      canvas.translate(w * (0.4 + 0.5 * e + i * 0.05), h * (0.25 - 0.9 * e));
      canvas.rotate((i.isEven ? 1 : -1) * 0.6 * e);
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w * 0.42, height: h * 0.26), const Radius.circular(6));
      canvas.drawRRect(r, Paint()..color = _noteGreen.withValues(alpha: 1 - p));
      canvas.drawRRect(r, Paint()..color = _navy.withValues(alpha: 1 - p)..style = PaintingStyle.stroke..strokeWidth = 2);
      canvas.restore();
    }
    for (var i = 0; i < 4; i++) {
      final p = ((t - 0.4 - i * 0.1) / 0.3).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final y = h * (-0.2 + 1.05 * Curves.bounceOut.transform(p)) - i * 4;
      final x = w * (0.74 + 0.06 * sin(i * 1.7));
      final oval = Rect.fromCenter(center: Offset(x, y), width: w * 0.16, height: 14);
      canvas.drawOval(oval, Paint()..color = kYellow.withValues(alpha: 1 - p * 0.6));
      canvas.drawOval(oval, Paint()..color = _navy.withValues(alpha: 1 - p * 0.6)..style = PaintingStyle.stroke..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_WalletPainter old) => old.notes != notes || old.coins != coins || old.t != t;
}
