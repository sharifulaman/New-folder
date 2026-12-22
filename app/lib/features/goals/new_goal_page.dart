import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../core/goal_types.dart';
import '../../core/money.dart';
import '../../core/money_rules.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// 17 New goal.
class NewGoalPage extends ConsumerStatefulWidget {
  const NewGoalPage({super.key});

  @override
  ConsumerState<NewGoalPage> createState() => _NewGoalPageState();
}

class _NewGoalPageState extends ConsumerState<NewGoalPage> {
  GoalType _type = GoalType.gadget;
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _saved = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _saved.dispose();
    super.dispose();
  }

  bool get _ok => _name.text.trim().isNotEmpty && parsePaisa(_price.text) > 0;

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(monthSummaryProvider);
    final bangla = ref.watch(settingsStateProvider).bangla;
    final goals = (ref.watch(goalsProvider).value ?? const []).where((g) => g.finishedAt == null).toList();
    final need = parsePaisa(_price.text) - parsePaisa(_saved.text);
    final days = m.enoughData && need > 0 ? daysForGoal(price: parsePaisa(_price.text), saved: parsePaisa(_saved.text), perDay: m.perDay) : null;

    Widget note;
    if (!m.enoughData) {
      note = const YellowNote(text: 'I need a few more days to know how fast you save.');
    } else if (days == null) {
      note = const YellowNote(text: 'You are not saving yet. Try spending Tk 100 less each day.');
    } else {
      final after = goals.isEmpty ? '.' : ', once the ${goals.last.name.toLowerCase()} is bought.';
      note = YellowNote(
        bold: '$days ${days == 1 ? 'day' : 'days'}',
        text: 'at your usual saving of Tk ${formatWhole(m.perDay, bangla: bangla)} a day$after',
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'What do you want to buy?'),
          Expanded(
            child: ListView(children: [
              const SizedBox(height: 8),
              ChoiceTiles<GoalType>(
                items: [for (final t in GoalType.values) ChoiceItem(t, t.label, t.icon)],
                selected: _type,
                onSelect: (t) => setState(() => _type = t),
              ),
              LabeledField(label: 'Name', controller: _name, hint: 'Headphones', onChanged: (_) => setState(() {})),
              LabeledField(
                label: 'Price in taka',
                controller: _price,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                hint: '4,500',
                onChanged: (_) => setState(() {}),
              ),
              LabeledField(
                label: 'Already saved',
                controller: _saved,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                hint: '0',
                help: 'Money you have put aside for this',
                onChanged: (_) => setState(() {}),
              ),
              note,
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(kPagePadding),
            child: PrimaryButton(
              label: 'Add goal',
              section: Section.goals,
              onPressed: !_ok
                  ? null
                  : () async {
                      await ref.read(goalRepositoryProvider).add(
                            name: _name.text.trim(),
                            type: _type.name,
                            price: parsePaisa(_price.text),
                            saved: parsePaisa(_saved.text),
                          );
                      if (context.mounted) context.pop();
                    },
            ),
          ),
        ]),
      ),
    );
  }
}
