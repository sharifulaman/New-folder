import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ai/gemini_client.dart';
import '../../app/tokens.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// Ask about your spending. Needs your own Gemini key; sends only summed totals.
class AssistantPage extends ConsumerStatefulWidget {
  const AssistantPage({super.key});

  @override
  ConsumerState<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends ConsumerState<AssistantPage> {
  final _key = TextEditingController();
  final _model = TextEditingController();
  final _q = TextEditingController();
  final _chat = <(bool, String)>[];
  bool _hasKey = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final k = await readGeminiKey();
    _model.text = await geminiModel();
    if (mounted) setState(() => _hasKey = k != null && k.isNotEmpty);
  }

  @override
  void dispose() {
    _key.dispose();
    _model.dispose();
    _q.dispose();
    super.dispose();
  }

  Future<void> _saveKey() async {
    if (_key.text.trim().isEmpty) return;
    await saveGeminiKey(_key.text);
    await setGeminiModel(_model.text);
    _key.clear();
    if (mounted) setState(() => _hasKey = true);
  }

  Future<void> _remove() async {
    await clearGeminiKey();
    _chat.clear();
    await _load();
  }

  Future<void> _ask() async {
    final q = _q.text.trim();
    if (q.isEmpty || _busy) return;
    _q.clear();
    setState(() {
      _chat.add((true, q));
      _busy = true;
    });
    String answer;
    try {
      final all = ref.read(allEntriesProvider).value ?? const [];
      final summary = spendingSummary(all, ref.read(settingsProvider).categoryBudget, DateTime.now());
      answer = await askGemini(question: q, summary: summary);
    } on GeminiException catch (e) {
      answer = e.message;
    }
    if (mounted) {
      setState(() {
        _chat.add((false, answer));
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Ask Takzo', bangla: 'টাকজোকে জিজ্ঞেস করুন'),
          if (!_hasKey)
            Expanded(
              child: ListView(children: [
                const HintLine('Optional. Paste your own Gemini API key. It stays in Android Keystore on this phone.'),
                const YellowNote(
                    bold: 'What is sent:',
                    text: 'Only this month\'s totals per category and your budgets, with your question. '
                        'Never SMS, titles, card or account numbers.'),
                LabeledField(label: 'Gemini API key', controller: _key, obscure: true),
                LabeledField(label: 'Model', controller: _model),
                Padding(
                  padding: const EdgeInsets.fromLTRB(kPagePadding, 16, kPagePadding, 0),
                  child: PrimaryButton(label: 'Turn on', onPressed: _saveKey),
                ),
              ]),
            )
          else ...[
            Expanded(
              child: ListView(padding: const EdgeInsets.all(kPagePadding), children: [
                if (_chat.isEmpty) const HintLine('Try: "Which category cost me most this month?"'),
                for (final m in _chat)
                  Align(
                    alignment: m.$1 ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(12),
                      constraints: const BoxConstraints(maxWidth: 320),
                      decoration: BoxDecoration(
                        color: m.$1 ? const Color(0xFFDFF5EC) : const Color(0xFFF2F5FA),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(m.$2, style: const TextStyle(color: kInk)),
                    ),
                  ),
                if (_busy) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
                TextButton(onPressed: _remove, child: const Text('Remove key')),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(kPagePadding, 4, kPagePadding, kPagePadding),
              child: Row(children: [
                Expanded(child: TextField(controller: _q, onSubmitted: (_) => _ask(), decoration: const InputDecoration(hintText: 'Ask about your spending'))),
                IconButton(onPressed: _busy ? null : _ask, icon: const Icon(Icons.send)),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}
