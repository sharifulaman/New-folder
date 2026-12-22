import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../data/providers.dart';
import '../../sms/sms_processor.dart';
import '../../widgets/widgets.dart';

/// 01 Loading. Does the real work behind the picture: opens the lock, reads SMS that came while the
/// app was closed, adds up today. The first time the animation plays (about 6 seconds);
/// after that the app goes on as soon as it is ready (about 1 second).
class LoadingPage extends ConsumerStatefulWidget {
  const LoadingPage({super.key});

  @override
  ConsumerState<LoadingPage> createState() => _LoadingPageState();
}

class _LoadingPageState extends ConsumerState<LoadingPage> {
  static const _steps = [
    ('Opening your lock', 'লক খুলছে'),
    ('Reading new SMS', 'নতুন মেসেজ পড়ছে'),
    ('Adding up today', 'আজকের হিসাব হচ্ছে'),
    ('Ready', 'তৈরি'),
  ];
  int _step = 0;
  double _progress = 0;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _go();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _to(int step) {
    if (!mounted) return;
    setState(() {
      _step = step;
      _progress = (step + 1) / 4;
    });
  }

  Future<void> _go() async {
    final settings = ref.read(settingsProvider);
    final firstTime = !settings.seenIntro;
    final minWait = Future.delayed(firstTime ? const Duration(seconds: 6) : const Duration(milliseconds: 900));
    // The database was opened before this page (the key is in Android Keystore).
    // First time, each step stays a little so the story can be seen.
    Future<void> pause() => firstTime ? Future.delayed(const Duration(milliseconds: 1300)) : Future.value();
    await ref.read(banksProvider.future);
    _to(0);
    await pause();
    await ref.read(smsSyncProvider).syncMissed().timeout(const Duration(seconds: 4)).catchError((_) => SmsBatchResult());
    _to(1);
    await pause();
    await ref.read(todayEntriesProvider.future).timeout(const Duration(seconds: 2)).catchError((_) => const <Never>[]);
    _to(2);
    await minWait;
    _to(3);
    if (firstTime) await settings.setSeenIntro(true);
    if (!mounted) return;
    context.go(settings.onboarded ? '/today' : '/welcome');
  }

  @override
  Widget build(BuildContext context) {
    final (en, bn) = _steps[_step];
    return Scaffold(
      backgroundColor: Section.today.main,
      body: Stack(children: [
        const Positioned(left: 0, right: 0, bottom: 0, height: 500, child: LoadingScene()),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(kPagePadding, 32, kPagePadding, 0),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                AppIconTile.of(ref.read(settingsStateProvider).appIcon, size: 64),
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
              Padding(padding: const EdgeInsets.symmetric(horizontal: 40), child: LoadingSegments(progress: _progress)),
              const SizedBox(height: 12),
              Text('$en  $bn',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: kFontFamily, fontSize: 15, color: Colors.white)),
            ]),
          ),
        ),
      ]),
    );
  }
}
