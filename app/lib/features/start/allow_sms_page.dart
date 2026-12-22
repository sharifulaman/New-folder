import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../data/providers.dart';
import '../../sms/sms_processor.dart';
import '../../widgets/widgets.dart';

enum _Stage { ask, granted, reading, done, denied }

/// 04 Allow SMS. Explain first, then ask. "Not now, I will type" works fully.
class AllowSmsPage extends ConsumerStatefulWidget {
  const AllowSmsPage({super.key, this.onboarding = false});
  final bool onboarding;

  @override
  ConsumerState<AllowSmsPage> createState() => _AllowSmsPageState();
}

class _AllowSmsPageState extends ConsumerState<AllowSmsPage> {
  _Stage _stage = _Stage.ask;
  SmsBatchResult? _result;

  void _leave() => widget.onboarding ? context.go('/today') : context.pop();

  Future<void> _allow() async {
    final granted = await ref.read(smsPlatformProvider).requestPermission();
    if (!mounted) return;
    if (granted) {
      await ref.read(settingsStateProvider.notifier).setSmsOn(true);
      setState(() => _stage = _Stage.granted);
    } else {
      setState(() => _stage = _Stage.denied);
    }
  }

  Future<void> _read30Days() async {
    setState(() => _stage = _Stage.reading);
    final r = await ref.read(smsSyncProvider).importDays(30);
    if (mounted) setState(() { _result = r; _stage = _Stage.done; });
  }

  Future<void> _onlyNew() async {
    await ref.read(smsSyncProvider).startFromNow();
    if (mounted) _leave();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          BackTitleBar(title: '', onBack: _leave),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: kPagePadding), children: [
              const SmsPreviewCard(),
              const SizedBox(height: 24),
              ..._body(),
            ]),
          ),
          Padding(padding: const EdgeInsets.all(kPagePadding), child: _buttons()),
        ]),
      ),
    );
  }

  List<Widget> _body() => switch (_stage) {
        _Stage.ask => const [
            AppText('Let Takzo read your bank SMS', size: 30, weight: FontWeight.w700, maxLines: 3),
            SizedBox(height: 4),
            AppText.small('শুধু ব্যাংক আর ওয়ালেটের মেসেজ পড়া হবে, অন্য কিছু নয়।', maxLines: 3),
            SizedBox(height: 12),
            InfoPoint(icon: Icons.chat_bubble_outline, title: 'Bank messages only', text: 'Personal SMS are skipped'),
            InfoPoint(icon: Icons.lock_outline, title: 'OTP codes are never saved', text: 'They are ignored straight away'),
            InfoPoint(icon: Icons.smartphone, title: 'Everything stays on this phone', text: 'Nothing is uploaded'),
          ],
        _Stage.granted => const [
            AppText('SMS reading is on', size: 30, weight: FontWeight.w700, maxLines: 3),
            SizedBox(height: 8),
            AppText.body('Do you want me to read the bank messages from the last 30 days too?', maxLines: 4),
          ],
        _Stage.reading => const [
            AppText('Reading your messages...', size: 30, weight: FontWeight.w700, maxLines: 3),
            SizedBox(height: 16),
            LinearProgressIndicator(),
          ],
        _Stage.done => [
            const AppText('All done', size: 30, weight: FontWeight.w700),
            const SizedBox(height: 8),
            AppText.body(_summary(), maxLines: 5),
          ],
        _Stage.denied => const [
            AppText('Android did not allow it', size: 30, weight: FontWeight.w700, maxLines: 3),
            SizedBox(height: 8),
            AppText.body(
              'You can still type your spending. Or try again.\n\n'
              'If Android blocked it for an app installed from a file: open Settings, Apps, Takzo, tap the three dots, '
              'choose "Allow restricted settings", then allow SMS.',
              maxLines: 12,
            ),
          ],
      };

  String _summary() {
    final r = _result;
    if (r == null) return '';
    final parts = <String>['${r.added} messages added'];
    if (r.toCheck > 0) parts.add('${r.toCheck} need a quick check');
    if (r.duplicates + r.merged > 0) parts.add('${r.duplicates + r.merged} were the same payment twice');
    return '${parts.join(', ')}.';
  }

  Widget _buttons() => switch (_stage) {
        _Stage.ask => Column(mainAxisSize: MainAxisSize.min, children: [
            PrimaryButton(label: 'Allow SMS reading', onPressed: _allow),
            TextLinkButton(label: 'Not now, I will type', onPressed: _leave),
          ]),
        _Stage.granted => Column(mainAxisSize: MainAxisSize.min, children: [
            PrimaryButton(label: 'Read the last 30 days', onPressed: _read30Days),
            TextLinkButton(label: 'Only new messages', onPressed: _onlyNew),
          ]),
        _Stage.reading => const SizedBox(height: 56),
        _Stage.done => PrimaryButton(label: 'Continue', onPressed: _leave),
        _Stage.denied => Column(mainAxisSize: MainAxisSize.min, children: [
            PrimaryButton(label: 'Try again', onPressed: _allow),
            TextLinkButton(label: 'Not now, I will type', onPressed: _leave),
          ]),
      };
}
