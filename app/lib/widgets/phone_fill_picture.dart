import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/tokens.dart';

/// A tilted phone that fills with a yellow wave as the goal is saved. Fills in 0.9 s.
class PhoneFillPicture extends StatelessWidget {
  const PhoneFillPicture({super.key, required this.percent, this.width = 150});
  final int percent;
  final double width;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: '$percent percent saved',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: percent.clamp(0, 100) / 100),
        duration: still ? Duration.zero : const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, fill, __) => SizedBox(
          width: width,
          height: width * 1.55,
          child: CustomPaint(painter: _PhonePainter(fill: fill, percent: percent)),
        ),
      ),
    );
  }
}

class _PhonePainter extends CustomPainter {
  _PhonePainter({required this.fill, required this.percent});
  final double fill;
  final int percent;

  static const _navy = Color(0xFF101A33);

  @override
  void paint(Canvas canvas, Size s) {
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.rotate(0.07);
    canvas.translate(-s.width / 2, -s.height / 2);

    final body = RRect.fromRectAndRadius(Rect.fromLTWH(8, 4, s.width - 16, s.height - 8), const Radius.circular(30));
    canvas.drawRRect(body, Paint()..color = _navy);

    // Wave inside the phone.
    final inner = body.deflate(6);
    canvas.save();
    canvas.clipRRect(inner);
    final h = inner.height * fill;
    final top = inner.bottom - h;
    if (fill > 0) {
      final path = Path()..moveTo(inner.left, inner.bottom)..lineTo(inner.left, top);
      for (var x = 0.0; x <= inner.width; x += 4) {
        path.lineTo(inner.left + x, top + math.sin(x / inner.width * 2 * math.pi) * 6);
      }
      path..lineTo(inner.right, inner.bottom)..close();
      canvas.drawPath(path, Paint()..color = kYellow);
    }
    canvas.restore();

    canvas.drawRRect(body, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 7);
    // Speaker.
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(s.width / 2, 34), width: s.width * 0.3, height: 12), const Radius.circular(6)),
        Paint()..color = Colors.white);
    // Percent bubble.
    final bubble = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s.width / 2, s.height * 0.5), width: s.width * 0.62, height: 50), const Radius.circular(25));
    canvas.drawRRect(bubble, Paint()..color = Colors.white);
    final tp = TextPainter(
      text: TextSpan(text: '$percent%', style: const TextStyle(fontFamily: kFontFamily, fontSize: 24, fontWeight: FontWeight.w700, color: kInk)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(bubble.center.dx - tp.width / 2, bubble.center.dy - tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PhonePainter o) => o.fill != fill || o.percent != percent;
}
