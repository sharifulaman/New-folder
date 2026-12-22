import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import '../core/money.dart';
import '../core/report_math.dart';

/// Report bars, each split into category colours. Tap one to pick it, tap again to let go.
/// Drawn with CustomPainter so it matches the design. Pieces grow in one after another.
class StackedBarChart extends StatefulWidget {
  const StackedBarChart({super.key, required this.bars, required this.selected, required this.onSelect, this.bangla = false});
  final List<ReportBar> bars;
  final int? selected;
  final ValueChanged<int?> onSelect;
  final bool bangla;

  @override
  State<StackedBarChart> createState() => _StackedBarChartState();
}

class _StackedBarChartState extends State<StackedBarChart> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(vsync: this);
  int _lastBarCount = -1;

  static const _perBar = 0.5; // seconds
  static const _stagger = 0.08;

  void _play(int n) {
    _lastBarCount = n;
    final seconds = _perBar + n * _stagger;
    _ctl.duration = Duration(milliseconds: (seconds * 1000).round());
    _ctl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(StackedBarChart old) {
    super.didUpdateWidget(old);
    // Grow again only when the set of bars changes (Day, Week, Month), not on a tap.
    if (old.bars.length != widget.bars.length || old.bars.first.start != widget.bars.first.start) {
      _play(widget.bars.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final noMotion = MediaQuery.disableAnimationsOf(context);
    if (_lastBarCount == -1) {
      if (noMotion) {
        _ctl.value = 1;
        _lastBarCount = widget.bars.length;
      } else {
        _play(widget.bars.length);
      }
    }
    final n = widget.bars.length;
    return LayoutBuilder(builder: (context, box) {
      final slot = box.maxWidth / n;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final i = (d.localPosition.dx / slot).floor().clamp(0, n - 1);
          widget.onSelect(widget.selected == i ? null : i);
        },
        child: Semantics(
          label: 'Spending chart',
          child: AnimatedBuilder(
            animation: _ctl,
            builder: (_, __) => CustomPaint(
              size: Size(box.maxWidth, 270),
              painter: _BarPainter(
                bars: widget.bars,
                selected: widget.selected,
                seconds: noMotion ? 99 : _ctl.value * (_perBar + n * _stagger),
                text: c.text,
                sub: c.subText,
                pill: c.isBlack || c.page != Colors.white ? c.selected : kInk,
                bangla: widget.bangla,
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.bars, required this.selected, required this.seconds, required this.text, required this.sub, required this.pill, required this.bangla});
  final List<ReportBar> bars;
  final int? selected;
  final double seconds;
  final Color text;
  final Color sub;
  final Color pill;
  final bool bangla;

  TextPainter _tp(String s, double size, FontWeight w, Color color) =>
      TextPainter(text: TextSpan(text: s, style: TextStyle(fontFamily: kFontFamily, fontSize: size, fontWeight: w, color: color)), textDirection: TextDirection.ltr, maxLines: 1)..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final n = bars.length;
    final slot = size.width / n;
    final barW = math.min(slot * 0.76, 76.0);
    const labelH = 40.0, topPad = 30.0, gap = 4.0;
    final chartH = size.height - labelH - topPad;
    final maxTotal = bars.fold<int>(0, (m, b) => math.max(m, b.total));
    final baseY = size.height - labelH;

    for (var i = 0; i < n; i++) {
      final b = bars[i];
      final cx = slot * i + slot / 2;
      final faded = selected != null && selected != i;
      final grow = ((seconds - i * 0.08) / 0.5).clamp(0.0, 1.0);
      final ease = Curves.easeOutCubic.transform(grow);

      if (b.total > 0 && maxTotal > 0) {
        final fullH = math.max(chartH * b.total / maxTotal, 12.0) * ease;
        final cats = b.byCategory.entries.where((e) => e.value > 0).toList()
          ..sort((a, c) => a.key.index.compareTo(c.key.index));
        // Piece heights share the bar height; every piece keeps at least 5 px.
        final room = fullH - gap * (cats.length - 1);
        const minH = 5.0;
        final raw = [for (final e in cats) e.value / b.total * room];
        final extra = raw.where((h) => h < minH).length * minH - raw.where((h) => h < minH).fold(0.0, (a, h) => a + h);
        final bigSum = raw.where((h) => h >= minH).fold(0.0, (a, h) => a + h);
        var y = baseY;
        for (var k = 0; k < cats.length; k++) {
          var h = raw[k] < minH ? minH : raw[k] * (bigSum <= 0 ? 1 : (bigSum - extra) / bigSum);
          if (h < 1) h = 1;
          final r = Rect.fromLTWH(cx - barW / 2, y - h, barW, h);
          final color = cats[k].key.solid;
          canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(math.min(10, h / 2))),
              Paint()..color = faded ? color.withValues(alpha: 0.28) : color);
          y -= h + gap;
        }
        final tp = _tp(formatWhole(b.total, bangla: bangla), 15, FontWeight.w700, faded ? sub.withValues(alpha: 0.6) : text);
        tp.paint(canvas, Offset(cx - tp.width / 2, baseY - fullH - 8 - tp.height));
      }

      final isSel = selected == i;
      final lbl = _tp(b.label, 17, isSel ? FontWeight.w700 : FontWeight.w600, isSel ? Colors.white : sub);
      if (isSel) {
        final pr = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, baseY + 22), width: lbl.width + 28, height: 34), const Radius.circular(17));
        canvas.drawRRect(pr, Paint()..color = pill);
      }
      lbl.paint(canvas, Offset(cx - lbl.width / 2, baseY + 22 - lbl.height / 2));
    }
  }

  @override
  bool shouldRepaint(_BarPainter o) =>
      o.seconds != seconds || o.selected != selected || o.bars != bars || o.text != text || o.bangla != bangla;
}
