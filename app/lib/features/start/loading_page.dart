import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../data/providers.dart';
import '../../sms/sms_processor.dart';
import '../../widgets/widgets.dart';

/// 01 Loading. Opens the lock, then goes to Welcome (first time) or Today.
/// Phase 1 keeps it short (1 second). The long animation comes in phase 5.
class LoadingPage extends ConsumerStatefulWidget {
  const LoadingPage({super.key});

  @override
  ConsumerState<LoadingPage> createState() => _LoadingPageState();
}

class _LoadingPageState extends ConsumerState<LoadingPage> {
  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    await Future.wait([
      ref.read(banksProvider.future),
      Future.delayed(const Duration(seconds: 1)),
      // Read SMS that arrived while the app was closed. Never make the user wait long.
      ref.read(smsSyncProvider).syncMissed().timeout(const Duration(seconds: 4)).catchError((_) => SmsBatchResult()),
    ]);
    if (!mounted) return;
    context.go(ref.read(settingsProvider).onboarded ? '/today' : '/welcome');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Section.today.main,
      body: SafeArea(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          SvgPicture.asset('assets/illustrations/loading-rickshaw.svg', width: 300),
          const SizedBox(height: 24),
          const AppText('Takzo', size: 40, weight: FontWeight.w700, color: Colors.white),
          const AppText('ট্যাকজো', size: TextSizes.sectionTitle, color: kYellow),
          const SizedBox(height: 24),
          const SizedBox(
            width: 160,
            child: LinearProgressIndicator(color: kYellow, backgroundColor: Colors.white24, minHeight: 6),
          ),
        ]),
      ),
    );
  }
}
