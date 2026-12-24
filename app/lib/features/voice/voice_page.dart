import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../core/categories.dart';
import '../../core/dates.dart';
import '../../data/banks.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../sms/sms_gate.dart';
import '../../sms/sms_parser.dart';
import '../../voice/speech_input.dart';
import '../../voice/voice_parser.dart';
import '../../widgets/widgets.dart';
import 'spoken_entry_sheet.dart';

/// 07 Add by voice. Say it, read what was heard, change anything, then Save. Nothing is saved before that.
class VoicePage extends ConsumerStatefulWidget {
  const VoicePage({super.key});

  @override
  ConsumerState<VoicePage> createState() => _VoicePageState();
}

class _VoicePageState extends ConsumerState<VoicePage> {
  bool _listening = false;
  double _level = 0;
  String _heard = '';
  String? _message;
  List<SpokenDraft> _drafts = [];
  late final SpeechInput _speech = ref.read(speechInputProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _listen());
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  bool get _bangla => ref.read(settingsStateProvider).bangla;

  Future<void> _listen() async {
    if (!mounted) return;
    setState(() {
      _listening = true;
      _heard = '';
      _drafts = [];
      _message = null;
    });
    final started = await _speech.start(
      bangla: _bangla,
      onText: (text, done) {
        if (!mounted) return;
        setState(() => _heard = text);
        if (done) _finish();
      },
      onLevel: (l) {
        if (mounted) setState(() => _level = l);
      },
      onError: (m) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          if (m == 'no_bangla') {
            _message = null;
            _showBanglaHelp();
          } else {
            _message = 'I could not hear you. Tap the mic and try again.';
          }
        });
      },
    );
    if (!started && mounted) {
      setState(() {
        _listening = false;
        _message ??= 'I need the microphone to hear you. You can type instead.';
      });
    } else if (started && !ref.read(settingsProvider).voiceNoticeSeen && mounted) {
      await ref.read(settingsProvider).setVoiceNoticeSeen(true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 6),
            content: Text('Some phones need internet to understand Bangla speech. Your voice is not saved by Takzo.')));
      }
    }
  }

  void _showBanglaHelp() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const AppText.section('বাংলা ভয়েস সেট আপ করুন'),
        content: const Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          AppText.body('This phone cannot understand Bangla speech yet. To fix it:', maxLines: 3),
          SizedBox(height: 12),
          AppText.body('1. Open phone Settings', maxLines: 2),
          AppText.body('2. Go to System → Languages & input → Speech', maxLines: 2),
          AppText.body('3. Download "বাংলা (বাংলাদেশ)" language pack', maxLines: 2),
          SizedBox(height: 12),
          AppText.small('After downloading, Bangla voice will work offline too.', maxLines: 3),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Type instead')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(settingsStateProvider.notifier).setLanguage('en');
              _listen();
            },
            child: const Text('Use English'),
          ),
        ],
      ),
    );
  }

  Future<void> _stop() async {
    await _speech.stop();
    _finish();
  }

  void _finish() {
    if (!mounted) return;
    final found = parseSpoken(_heard, toDhaka(ref.read(nowProvider)));
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    final banks = ref.read(banksProvider).value ?? const <Bank>[];
    setState(() {
      _listening = false;
      _drafts = [for (final r in found.records) _draftOf(r, accounts, banks)];
      if (_drafts.isEmpty && _heard.trim().isNotEmpty) {
        _message = 'I did not hear an amount. Try: "rickshaw 80 taka".';
      }
    });
  }

  SpokenDraft _draftOf(SmsRecord r, List<Account> accounts, List<Bank> banks) {
    final bank = r.acct == 'Cash' ? null : matchBank(r.acct, banks);
    final found = r.acct == 'Cash'
        ? accounts.where((a) => a.kind == AccountKind.cash)
        : accounts.where((a) => a.bankId == bank?.id);
    final kind = EntryKind.values.byName(r.kind);
    final note = r.note.trim();
    return SpokenDraft(
      kind: kind,
      amount: r.amount,
      category: kind == EntryKind.expense ? Category.fromId(r.cat) : Category.other,
      accountName: r.acct,
      accountId: found.isEmpty ? null : found.first.id,
      toCash: kind == EntryKind.transfer,
      title: note.isEmpty ? '' : note[0].toUpperCase() + note.substring(1),
      at: recordTime(r),
    );
  }

  Future<void> _edit(SpokenDraft d) async {
    final choice = await editSpokenDraft(context, d, bangla: _bangla);
    if (!mounted) return;
    switch (choice) {
      case DraftEdit.amount:
        final v = await askAmount(context, title: 'Amount', initial: d.amount);
        if (v != null) d.amount = v;
      case DraftEdit.account:
        final a = await pickAccount(context, selectedId: d.accountId);
        if (a != null) {
          d.accountId = a.id;
          d.accountName = ref.read(accountNameProvider)(a.id);
        }
      case DraftEdit.delete:
        _drafts.remove(d);
      case null:
        break;
    }
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    final repo = ref.read(entryRepositoryProvider);
    final accounts = ref.read(accountRepositoryProvider);
    final banks = ref.read(banksProvider).value ?? await loadBanks();
    for (final d in _drafts) {
      final id = d.accountId ?? (await accounts.forBankName(d.accountName, banks)).id;
      final cash = d.kind == EntryKind.transfer ? (await accounts.cash())?.id : null;
      await repo.add(
        kind: d.kind,
        amount: d.amount,
        accountId: id,
        toAccountId: cash,
        category: d.kind == EntryKind.expense ? d.category.name : 'other',
        title: d.title.isEmpty ? d.category.en : d.title,
        at: d.at,
        source: EntrySource.voice,
      );
    }
    if (!mounted) return;
    final n = _drafts.length;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating, content: Text(n == 1 ? 'Saved 1 entry' : 'Saved $n entries')));
    context.canPop() ? context.pop() : context.go('/today');
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(accountNameProvider);
    final bangla = ref.watch(settingsStateProvider).bangla;
    final n = _drafts.length;
    final saveLabel = n == 1 ? 'Save' : (n == 2 ? 'Save both' : 'Save all');
    return Scaffold(
      backgroundColor: kInk,
      body: SafeArea(
        child: Column(children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(kPagePadding, 20, kPagePadding, 8),
            child: Align(alignment: Alignment.centerLeft, child: AppText.title('Say what you spent', color: Colors.white)),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: kPagePadding), children: [
              const SizedBox(height: 12),
              if (_heard.isNotEmpty)
                AppText('“$_heard”', size: 28, weight: FontWeight.w700, color: Colors.white, maxLines: 6)
              else
                AppText(_listening ? 'Listening…' : 'Tap the mic and say it.',
                    size: 28, weight: FontWeight.w700, color: Colors.white54),
              const SizedBox(height: 20),
              WaveformBars(level: _level, active: _listening),
              const SizedBox(height: 20),
              if (_message != null) AppText.body(_message!, color: Colors.white70),
              if (n > 0) ...[
                AppText.section(n == 1 ? 'I heard 1 entry' : 'I heard $n entries', color: Colors.white),
                const SizedBox(height: 4),
                const AppText.small('Tap one to change it. Nothing is saved yet.', color: Colors.white60, maxLines: 2),
                const SizedBox(height: 12),
                for (final d in _drafts)
                  SpokenEntryTile(
                    category: d.category,
                    title: d.title.isEmpty ? d.category.en : d.title,
                    line: '${d.kind == EntryKind.expense ? d.category.en : (d.kind == EntryKind.income ? 'Money in' : 'Moved')} · ${d.accountId == null ? d.accountName : name(d.accountId!)}',
                    paisa: d.amount,
                    income: d.kind == EntryKind.income,
                    bangla: bangla,
                    onTap: () => _edit(d),
                  ),
              ],
            ]),
          ),
          if (n > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 0),
              child: HeroButton(label: saveLabel, yellow: true, onPressed: _save, expand: true),
            ),
          Padding(
            padding: const EdgeInsets.all(kPagePadding),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              RoundIconButton(
                  icon: Icons.keyboard_outlined, label: 'Type instead', onPressed: () => context.pushReplacement('/add')),
              MicButton(listening: _listening, onPressed: _listening ? _stop : _listen),
              RoundIconButton(icon: Icons.close, label: 'Cancel', onPressed: () => context.canPop() ? context.pop() : context.go('/today')),
            ]),
          ),
        ]),
      ),
    );
  }
}
