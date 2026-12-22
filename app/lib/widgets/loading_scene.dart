import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/tokens.dart';
import '../core/words.dart';

/// 01 Loading picture: the sun rises, the city and road roll by, the family rickshaw rides in,
/// its wheels turn, and expenses fly into the mother's phone. Layers come from tool/split_loading_svg.py.
/// With "Remove animations" on, the last picture is shown and nothing moves.
class LoadingScene extends StatefulWidget {
  const LoadingScene({super.key});

  @override
  State<LoadingScene> createState() => _LoadingSceneState();
}

class _LoadingSceneState extends State<LoadingScene> with TickerProviderStateMixin {
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  // One long clock for everything that repeats. 26 s = the slowest layer.
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 26));

  static const _w = 390.0, _h = 500.0;
  static const _dir = 'assets/illustrations/loading';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _loop.stop();
    } else if (!_intro.isAnimating && _intro.value == 0) {
      _intro.forward();
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  Widget _layer(String name) => SvgPicture.asset('$_dir/$name.svg', width: _w, height: _h);

  /// Seconds since the loop started.
  double get _t => _loop.value * 26;

  double _roll(double period) => -((_t % period) / period) * _w;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return FittedBox(
      fit: BoxFit.cover,
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        width: _w,
        height: _h,
        child: AnimatedBuilder(
          animation: Listenable.merge([_intro, _loop]),
          builder: (context, _) {
            final i = _intro.value;
            double sun(double delay) =>
                const Cubic(.2, 1.2, .4, 1).transform(((i * 1.2 - delay) / 0.9).clamp(0.0, 1.0));
            final ride = -400 * (1 - const Cubic(.2, .8, .3, 1).transform((i * 1.2 / 1.1).clamp(0.0, 1.0)));
            final bob = still ? 0.0 : -1.5 + 1.5 * cos(_t / 1.6 * 2 * pi);
            final spin = still ? 0.0 : _t / 1.8 * 2 * pi;

            Widget rolling(String name, double period) => Transform.translate(
                  offset: Offset(still ? 0 : _roll(period), 0),
                  child: _layer(name),
                );
            Widget wheel(int n, Offset at) => Transform.translate(
                  offset: Offset(ride, 0),
                  child: Transform(origin: at, transform: Matrix4.rotationZ(spin), child: _layer('wheel_$n')),
                );

            return Stack(clipBehavior: Clip.hardEdge, children: [
              Transform.scale(scale: sun(0), origin: const Offset(214 - _w / 2, 212 - _h / 2), child: _layer('sun_outer')),
              Transform.scale(scale: sun(0.1), origin: const Offset(214 - _w / 2, 212 - _h / 2), child: _layer('sun_inner')),
              rolling('city_far', 26),
              rolling('city_near', 13),
              _layer('ground'),
              rolling('road', 4.2),
              Transform.translate(offset: Offset(ride, bob), child: _layer('rickshaw')),
              wheel(0, const Offset(118, 356)),
              wheel(1, const Offset(326, 358)),
              if (!still) ...[
                _FlyingChip(t: _t, delay: 1.2, from: const Offset(20, 32), by: const Offset(114, 200), dot: const Color(0xFF1B6FBF), label: 'Bazar', amount: '640'),
                _FlyingChip(t: _t, delay: 2.4, from: const Offset(236, 6), by: const Offset(-102, 226), dot: const Color(0xFF6B47D1), label: 'School', amount: '1,200'),
                _FlyingChip(t: _t, delay: 3.6, from: const Offset(150, -22), by: const Offset(-16, 254), dot: const Color(0xFF0B7A5E), label: 'Rickshaw', amount: '80'),
              ],
            ]);
          },
        ),
      ),
    );
  }
}

/// "Bazar 640" chip: appears, waits, then flies into the phone and disappears. Every 4.8 seconds.
class _FlyingChip extends StatelessWidget {
  const _FlyingChip({required this.t, required this.delay, required this.from, required this.by, required this.dot, required this.label, required this.amount});
  final double t;
  final double delay;
  final Offset from;
  final Offset by;
  final Color dot;
  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    if (t < delay) return const SizedBox.shrink();
    final p = ((t - delay) % 4.8) / 4.8;
    double opacity, scale;
    Offset move;
    if (p < .10) {
      final k = p / .10;
      opacity = k;
      scale = .7 + .3 * k;
      move = Offset(0, 20 * (1 - k));
    } else if (p < .42) {
      opacity = 1;
      scale = 1;
      move = Offset.zero;
    } else if (p < .62) {
      final k = Curves.easeIn.transform((p - .42) / .20);
      opacity = 1;
      scale = 1 - .85 * k;
      move = by * k;
    } else {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: from.dx + move.dx,
      top: from.dy + move.dy + 22,
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          alignment: Alignment.topLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [BoxShadow(color: Color(0x400E1630), blurRadius: 12, offset: Offset(0, 4))],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: dot, borderRadius: BorderRadius.circular(4))),
              const SizedBox(width: 6),
              Text('${context.tr(label)} ${context.bangla ? amount.replaceAllMapped(RegExp(r'\d'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]) : amount}',
                  style: const TextStyle(fontFamily: kFontFamily, fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The 4-colour loading line. [progress] 0 to 1.
class LoadingSegments extends StatelessWidget {
  const LoadingSegments({super.key, required this.progress});
  final double progress;

  static const _colours = [kYellow, kMint, Color(0xFFFF8FB8), Color(0xFFB79CFF)];

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        value: '${(progress * 100).round()}%',
        child: Row(children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: SizedBox(
                  height: 10,
                  child: Stack(children: [
                    Container(color: const Color(0xFF3D1A9A)),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: ((progress * 4) - i).clamp(0.0, 1.0)),
                      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 600),
                      builder: (_, v, __) => FractionallySizedBox(widthFactor: v, child: Container(color: _colours[i])),
                    ),
                  ]),
                ),
              ),
            ),
          ],
        ]),
      );
}

/// The whole 01 Loading screen picture: icon, name, tagline, progress and the rickshaw scene.
/// Used by LoadingPage, and by main() before the database is open, so the phone shows it at once.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, required this.icon, required this.progress, required this.step, required this.stepBn});

  /// The app icon tile (the user's chosen icon).
  final Widget icon;
  final double progress;
  final String step;
  final String stepBn;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Section.today.main,
      child: Stack(children: [
        const Positioned(left: 0, right: 0, bottom: 0, height: 500, child: LoadingScene()),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(kPagePadding, 32, kPagePadding, 0),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                icon,
                const SizedBox(width: 14),
                const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Takzo', style: TextStyle(fontFamily: kFontFamily, fontSize: 40, fontWeight: FontWeight.w700, color: Colors.white, height: 1)),
                  Text('ট্যাকজো', style: TextStyle(fontFamily: kFontFamily, fontSize: 20, color: Color(0xFFE8DFFF))),
                ]),
              ]),
              const SizedBox(height: 24),
              const Text('পরিবারের খরচ, এক জায়গায়',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: kFontFamily, fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
              const Text("Your family's spending, in one place",
                  textAlign: TextAlign.center, style: TextStyle(fontFamily: kFontFamily, fontSize: 16, color: Color(0xFFE8DFFF))),
              const SizedBox(height: 24),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 40), child: LoadingSegments(progress: progress)),
              const SizedBox(height: 12),
              Text('$step  $stepBn',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: kFontFamily, fontSize: 15, color: Colors.white)),
            ]),
          ),
        ),
      ]),
    );
  }
}
