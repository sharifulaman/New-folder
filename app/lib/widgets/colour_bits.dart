import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';
import 'app_text.dart';

/// A thick rounded slider with a gradient track and a big round knob (App colours).
class GradientSlider extends StatelessWidget {
  const GradientSlider({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    required this.colors,
    required this.knob,
    required this.onChanged,
  });
  final String label;
  final int value;
  final int max;
  final List<Color> colors;
  final Color knob;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      slider: true,
      label: label,
      value: '$value',
      increasedValue: '${math.min(max, value + 5)}',
      decreasedValue: '${math.max(0, value - 5)}',
      onIncrease: () => onChanged(math.min(max, value + 5)),
      onDecrease: () => onChanged(math.max(0, value - 5)),
      child: LayoutBuilder(builder: (context, box) {
        const knobSize = 34.0;
        final w = box.maxWidth;
        void set(double dx) => onChanged(((dx / w).clamp(0.0, 1.0) * max).round());
        final x = (value / max) * (w - knobSize);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => set(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => set(d.localPosition.dx),
          child: SizedBox(
            height: kTouchMin,
            child: Stack(alignment: Alignment.centerLeft, children: [
              Container(
                height: 18,
                decoration: BoxDecoration(gradient: LinearGradient(colors: colors), borderRadius: BorderRadius.circular(9)),
              ),
              Positioned(
                left: x,
                child: Container(
                  width: knobSize,
                  height: knobSize,
                  decoration: BoxDecoration(
                    color: knob,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 5),
                    boxShadow: const [BoxShadow(color: Color(0x660E1630), blurRadius: 8, offset: Offset(0, 2))],
                  ),
                ),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

/// Round colour button with a dark ring when chosen.
class ColourDot extends StatelessWidget {
  const ColourDot({super.key, required this.color, required this.selected, required this.label, required this.onTap, this.size = 44});
  final Color color;
  final bool selected;
  final String label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? context.colors.text : Colors.transparent),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(color: context.colors.raised, width: 3),
              ),
            ),
          ),
        ),
      );
}

/// A ready theme: a circle cut in four, one quarter per section colour.
class QuadrantCircle extends StatelessWidget {
  const QuadrantCircle({super.key, required this.colors, required this.label, required this.selected, required this.onTap});
  final List<Color> colors;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? c.text : Colors.transparent, width: 3)),
            child: ClipOval(
              child: Column(children: [
                Expanded(child: Row(children: [Expanded(child: ColoredBox(color: colors[3])), Expanded(child: ColoredBox(color: colors[0]))])),
                Expanded(child: Row(children: [Expanded(child: ColoredBox(color: colors[2])), Expanded(child: ColoredBox(color: colors[1]))])),
              ]),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AppText(label, size: TextSizes.smallest, weight: selected ? FontWeight.w700 : FontWeight.w500, maxLines: 1),
          ),
        ]),
      ),
    );
  }
}

/// Small phone-page picture for one section, with its name under it.
class SectionPreviewTile extends StatelessWidget {
  const SectionPreviewTile({super.key, required this.color, required this.icon, required this.label, required this.selected, required this.onTap});
  final Color color;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedSlide(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 300),
          offset: Offset(0, selected ? -0.03 : 0),
          child: Column(children: [
            Container(
              height: 118,
              decoration: BoxDecoration(
                color: c.sheet,
                borderRadius: BorderRadius.circular(kRadiusButton),
                border: Border.all(color: selected ? c.text : c.line, width: 3),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                Container(height: 56, color: color, alignment: Alignment.center, child: Icon(icon, color: Colors.white, size: 26)),
                const SizedBox(height: 10),
                for (final w in [0.75, 0.55])
                  FractionallySizedBox(
                    widthFactor: w,
                    child: Container(height: 6, margin: const EdgeInsets.only(bottom: 6), decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(3))),
                  ),
                const Spacer(),
                FractionallySizedBox(
                  widthFactor: 0.5,
                  child: Container(height: 12, margin: const EdgeInsets.only(bottom: 8), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6))),
                ),
              ]),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: selected ? c.text : Colors.transparent, borderRadius: BorderRadius.circular(12)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText(label, size: TextSizes.small, weight: FontWeight.w700, color: selected ? c.sheet : c.text, maxLines: 1),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
