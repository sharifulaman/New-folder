import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../core/dates.dart';
import '../../core/masking.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';
import 'check_answers.dart';

/// 09 Please check. One card for each message the app was not sure about.
class CheckPage extends ConsumerWidget {
  const CheckPage({super.key});

  String _question(Entry e, CheckType t, String account) => switch (t) {
        CheckType.sentMoney => 'You sent this from $account to ${e.title.replaceFirst('To ', '')}. What was it for?',
        CheckType.receivedMoney => 'This came into $account. What is it?',
        CheckType.refund => 'This looks like a refund into $account. Is it?',
        CheckType.cardBill => 'This looks like your own money moving. What is it?',
        CheckType.unread => e.title == 'Foreign currency payment'
            ? 'A foreign currency payment on $account. I need you to add the amount in taka.'
            : 'I could not read this message from $account.',
        CheckType.other => '${e.title} on $account. What was it for?',
      };

  Future<void> _answer(BuildContext context, WidgetRef ref, Entry e, CheckAnswer a) async {
    final repo = ref.read(entryRepositoryProvider);
    final rules = ref.read(ruleRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final key = ruleKey(e.title);
    await repo.update(applyAnswer(e, a).copyWith(
      toAccountId: a.kind == EntryKind.transfer ? Value(e.toAccountId) : const Value(null),
    ));
    final before = a.remember ? await rules.remember(key, a.category, a.kind) : null;
    showUndoSnack(messenger, a.remember ? 'Saved. I will remember this.' : 'Saved.', () async {
      await repo.update(e);
      if (a.remember) await rules.undoRemember(key, before);
    });
  }

  Future<void> _ignore(BuildContext context, WidgetRef ref, Entry e) async {
    final repo = ref.read(entryRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    await repo.delete(e.id);
    showUndoSnack(messenger, 'Message ignored', () => repo.restore(e));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(needsCheckProvider).value ?? const <Entry>[];
    final name = ref.watch(accountNameProvider);
    final bangla = ref.watch(settingsStateProvider).bangla;

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Please check'),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(title: 'All checked', text: 'Nothing to check right now.')
                : ListView(children: [
                    const HintLine('Tap an answer. I will remember it for next time.'),
                    for (final e in list) _card(context, ref, e, name(e.accountId), bangla),
                  ]),
          ),
          Padding(
            padding: const EdgeInsets.all(kPagePadding),
            child: PrimaryButton(label: 'Done', onPressed: () => context.pop()),
          ),
        ]),
      ),
    );
  }

  Widget _card(BuildContext context, WidgetRef ref, Entry e, String account, bool bangla) {
    final t = checkTypeOf(e);
    final when = '${dayGroupLabel(e.happenedAt)}, ${timeLabel(e.happenedAt)}';
    final chips = t == CheckType.unread
        ? [
            CheckAnswerChip(
              label: 'Add it myself',
              onTap: () async {
                await context.push('/add');
                await ref.read(entryRepositoryProvider).delete(e.id);
              },
            ),
            CheckAnswerChip(label: 'Ignore', onTap: () => _ignore(context, ref, e)),
          ]
        : [
            for (final a in answersFor(t)) CheckAnswerChip(label: a.label, onTap: () => _answer(context, ref, e, a)),
          ];
    return CheckCard(
      amount: t == CheckType.unread ? 'Tk ?' : 'Tk ${formatNumber(e.amount, bangla: bangla)}',
      when: when,
      question: _question(e, t, account),
      detail: t == CheckType.unread ? e.rawText : null,
      answers: chips,
    );
  }
}
