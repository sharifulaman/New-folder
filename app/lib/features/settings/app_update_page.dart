import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/words.dart';
import '../../data/providers.dart';
import '../../platform/phone_schedule.dart';
import '../../update/patch_service.dart';
import '../../update/update_info.dart';
import '../../update/update_service.dart';
import '../../widgets/widgets.dart';

/// 23, 23b, 23c App update. Big updates are a new APK from GitHub; small fixes come by themselves (Shorebird).
class AppUpdatePage extends ConsumerStatefulWidget {
  const AppUpdatePage({super.key, this.startNow = false});

  /// Opened from the "Update" button on the notification: start at once.
  final bool startNow;

  @override
  ConsumerState<AppUpdatePage> createState() => _AppUpdatePageState();
}

class _AppUpdatePageState extends ConsumerState<AppUpdatePage> {
  double? _progress; // null = not downloading
  bool _stop = false;
  String _version = '';
  PatchState _patch = PatchState.notSetUp;
  late bool _auto = ref.read(settingsProvider).autoUpdate;
  late bool _tell = ref.read(settingsProvider).tellUpdate;

  @override
  void initState() {
    super.initState();
    _loadInfo();
    if (widget.startNow) {
      ref.read(availableUpdateProvider.future).then((u) {
        if (u != null && mounted) _start(u);
      });
    }
  }

  Future<void> _loadInfo() async {
    String v = '';
    try {
      v = await ref.read(updateServiceProvider).currentVersion();
    } catch (_) {}
    final p = await ref.read(patchServiceProvider).state();
    if (mounted) {
      setState(() {
        _version = v;
        _patch = p;
      });
    }
  }

  void _say(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: AppText.body(m, color: Colors.white)));

  Future<void> _start(UpdateInfo u) async {
    final service = ref.read(updateServiceProvider);
    setState(() {
      _progress = 0;
      _stop = false;
    });
    try {
      final apk = await service.download(u, stop: () => _stop, progress: (p) {
        if (mounted) setState(() => _progress = p);
      });
      final why = await service.install(apk, u.build);
      if (why != null) _say(_whyNotInstalled(why));
    } on UpdateStopped {
      _say('Stopped. Nothing was changed.');
    } on StateError {
      _say('The downloaded file was not the right one, so it was deleted. Nothing was changed.');
    } catch (_) {
      _say('Could not download. Check the internet and try again.');
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  static String _whyNotInstalled(String code) => switch (code) {
        'no_permission' => 'Please allow Takzo to install updates on the page that opened, then tap Update now again.',
        'other_key' => 'This file was not made with Takzo\'s own key. It was not installed.',
        'other_app' => 'This file is a different app. It was not installed.',
        'not_newer' => 'This file is not newer than your app. It was not installed.',
        _ => 'This file is not a working app. It was deleted.',
      };

  Future<void> _setAuto(bool v) async {
    setState(() => _auto = v);
    await ref.read(settingsProvider).setAutoUpdate(v);
    try {
      await ref.read(phoneScheduleProvider).setUpdateCheck(on: true, wifiDownload: v);
    } catch (_) {}
  }

  Future<void> _setTell(bool v) async {
    setState(() => _tell = v);
    await ref.read(settingsProvider).setTellUpdate(v);
  }

  @override
  Widget build(BuildContext context) {
    final bangla = context.bangla;
    final async = ref.watch(availableUpdateProvider);
    final update = async.value;
    final checking = async.isLoading;
    final downloading = _progress != null;
    final news = update?.news(bangla) ?? const <String>[];
    final purple = Section.today;

    final (String title, String line) = switch ((checking, update, downloading)) {
      (true, _, _) => ('Checking…', 'দেখছি'),
      (_, final u?, true) => (
          'Downloading ${(_progress! * 100).round()}%',
          '${(_progress! * u.sizeMb).toStringAsFixed(1)} of ${u.sizeMb} MB',
        ),
      (_, final u?, false) => ('Version ${u.version} is ready', '${u.sizeMb} MB · নতুন ভার্সন'),
      _ => ('You are up to date', '${_version.isEmpty ? '' : 'Version $_version · '}সব ঠিক আছে'),
    };

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'App update', bangla: 'অ্যাপ আপডেট'),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 16), children: [
              _Hero(
                color: purple.main,
                ring: update == null && !checking ? 1 : (_progress ?? 0),
                done: update == null && !checking,
                title: title,
                line: line,
              ),
              if (news.isNotEmpty) ...[
                const SizedBox(height: 20),
                const TitleWithBangla("What's new", 'নতুন কী'),
                const SizedBox(height: 8),
                for (final (i, n) in news.indexed) _NewsRow(index: i, text: n),
              ],
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(color: context.colors.raised, borderRadius: BorderRadius.circular(kRadiusCard + 6)),
                child: Column(children: [
                  _Toggle(en: 'Update by itself', bn: 'নিজে নিজে', text: 'Downloads on Wi-Fi only', value: _auto, onChanged: _setAuto),
                  _Toggle(en: 'Tell me first', bn: 'আগে জানাবে', text: 'Shows a notification', value: _tell, onChanged: _setTell),
                ]),
              ),
              const SizedBox(height: 16),
              Row(children: [
                const Icon(Icons.verified_user_outlined, color: kPositiveText),
                const SizedBox(width: 12),
                const Expanded(child: AppText.small('Your expenses stay safe in every update.', maxLines: 2)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Icon(Icons.auto_fix_high, color: context.colors.subText),
                const SizedBox(width: 12),
                Expanded(child: AppText.small(_patchText(_patch), maxLines: 3)),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 16),
            child: switch ((update, downloading)) {
              (_, true) => PrimaryButton(label: 'Stop', color: kYellow, textColor: kInk, onPressed: () => _stop = true),
              (final u?, false) => PrimaryButton(label: 'Update now · আপডেট করুন', color: purple.main, onPressed: () => _start(u)),
              _ => PrimaryButton(
                  label: 'Check again',
                  color: kMint,
                  textColor: kInk,
                  onPressed: checking ? null : () => ref.invalidate(availableUpdateProvider),
                ),
            },
          ),
        ]),
      ),
    );
  }

  static String _patchText(PatchState p) => switch (p) {
        PatchState.notSetUp => 'Small fixes come by themselves once the app is set up for them.',
        PatchState.upToDate => 'Small fixes: you have the newest one.',
        PatchState.downloading => 'Small fixes: a new one is coming now.',
        PatchState.restartToFinish => 'Small fixes: a new one is ready. Close and open Takzo to use it.',
      };
}

class _Hero extends StatelessWidget {
  const _Hero({required this.color, required this.ring, required this.done, required this.title, required this.line});
  final Color color;
  final double ring;
  final bool done;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(kRadiusScreenCard + 6)),
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      child: Column(children: [
        SizedBox(
          width: 170,
          height: 170,
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _RingPainter(ring, track: Color.lerp(color, Colors.black, 0.3)!))),
            Center(child: SvgPicture.asset('assets/icons/tiger.svg', width: 108, height: 108)),
            if (done)
              Positioned(
                right: 2,
                bottom: 14,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(color: kMint, shape: BoxShape.circle),
                  child: const Icon(Icons.check, color: kInk),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 18),
        FittedBox(fit: BoxFit.scaleDown, child: AppText(title, size: TextSizes.pageTitle + 4, weight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 4),
        AppText(line, size: TextSizes.body, color: Colors.white.withValues(alpha: 0.85)),
      ]),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, {required this.track});
  final double value;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(7, 7, size.width - 14, size.height - 14);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, math.pi * 2, false, p..color = track);
    if (value > 0) canvas.drawArc(r, -math.pi / 2, math.pi * 2 * value.clamp(0, 1), false, p..color = kMint);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.track != track;
}

class _NewsRow extends StatelessWidget {
  const _NewsRow({required this.index, required this.text});
  final int index;
  final String text;

  static const _looks = [
    (Icons.dark_mode_outlined, Section.settings),
    (Icons.sentiment_satisfied_alt, Section.goals),
    (Icons.description_outlined, Section.reports),
    (Icons.auto_awesome_outlined, Section.today),
  ];

  @override
  Widget build(BuildContext context) {
    final (icon, section) = _looks[index % _looks.length];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: section.main, borderRadius: BorderRadius.circular(kRadiusControl)),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(child: AppText.name(text, maxLines: 2)),
      ]),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.en, required this.bn, required this.text, required this.value, required this.onChanged});
  final String en;
  final String bn;
  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TitleWithBangla(en, bn, small: true),
            AppText.small(text),
          ]),
        ),
        Switch(value: value, onChanged: onChanged, activeTrackColor: Section.today.main),
      ]),
    );
  }
}
