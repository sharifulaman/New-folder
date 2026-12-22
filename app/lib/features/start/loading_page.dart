import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
      body: LoadingView(
        icon: AppIconTile.of(ref.read(settingsStateProvider).appIcon, size: 64),
        progress: _progress,
        step: en,
        stepBn: bn,
      ),
    );
  }
}
