import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/dates.dart';
import '../../core/goal_plan.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';
import 'goal_texts.dart';

/// 16 Goal plan. Move the slider and the date changes straight away.
class GoalPlanPage extends ConsumerStatefulWidget {
  const GoalPlanPage({super.key, required this.goalId});
  final int goalId;

  @override
  ConsumerState<GoalPlanPage> createState() => _GoalPlanPageState();
}

class _GoalPlanPageState extends ConsumerState<GoalPlanPage> {
  static const _maxLess = 500; // taka a day
  late double _less = ref.read(settingsProvider).goalLess(widget.goalId) / 100;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final goal = ref.watch(goalsProvider).value?.where((g) => g.id == widget.goalId).firstOrNull;
    final m = ref.watch(monthSummaryProvider);
    final bangla = ref.watch(settingsStateProvider).bangla;
    if (goal == null) {
      return const Scaffold(body: SafeArea(child: BackTitleBar(title: 'Goal')));
    }
    final today = dayStart(ref.watch(nowProvider));
    final lessPaisa = _less.round() * 100;
    GoalPlan at(int less) => planFor(
        price: goal.price, saved: goal.saved, basePerDay: m.perDay, lessPerDay: less, enoughData: m.enoughData, today: today);
    final plan = at(lessPaisa);
    final base = at(0);
    final need = (goal.price - goal.saved).clamp(0, goal.price);
    final sooner = base.days != null && plan.days != null ? base.days! - plan.days! : 0;

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          BackTitleBar(title: goal.name),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
              const SizedBox(height: 8),
              BigNumberCard(
                big: plan.days == null ? '—' : '${plan.days}',
                line: plan.days == null ? noDaysMessage(m) : 'days until you can buy it',
                small: plan.date == null ? null : DateFormat('d MMMM yyyy').format(toDhaka(plan.date!)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPagePadding, 24, kPagePadding, 0),
                child: Row(children: [
                  const Expanded(child: AppText.section('Spend less each day')),
                  AppText('Tk ${_less.round()}', size: 32, weight: FontWeight.w700, color: c.sectionAccent(Section.goals)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPagePadding - 8),
                child: Slider(
                  value: _less,
                  min: 0,
                  max: _maxLess.toDouble(),
                  divisions: _maxLess ~/ 10,
                  activeColor: c.sectionAccent(Section.goals),
                  onChanged: (v) => setState(() => _less = v),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: kPagePadding),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  AppText.small('No change'),
                  AppText.small('Tk $_maxLess less'),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(kPagePadding, 16, kPagePadding, 8),
                child: AppText.body(
                  sooner > 0
                      ? 'You can buy it $sooner ${sooner == 1 ? 'day' : 'days'} sooner.'
                      : 'Move the slider to see how much sooner you can buy it.',
                  maxLines: 3,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
                child: Column(children: [
                  LineItem('Price', 'Tk ${formatWhole(goal.price, bangla: bangla)}'),
                  LineItem('Already saved', 'Tk ${formatWhole(goal.saved, bangla: bangla)}'),
                  LineItem('Still needed', 'Tk ${formatWhole(need, bangla: bangla)}'),
                  LineItem('You save each day', 'Tk ${formatWhole(m.perDay + lessPaisa, bangla: bangla)}'),
                ]),
              ),
              TextLinkButton(label: 'Delete this goal', section: Section.goals, onPressed: () => _delete(goal)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(kPagePadding),
            child: PrimaryButton(
              label: 'Use this plan',
              section: Section.goals,
              onPressed: () async {
                await ref.read(settingsProvider).setGoalLess(goal.id, lessPaisa);
                if (context.mounted) context.pop();
              },
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _delete(Goal goal) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${goal.name}"?'),
        content: const Text('The money you put aside for it is not lost, it is just no longer tracked here.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(goalRepositoryProvider).delete(goal.id);
    if (mounted) context.pop();
  }
}
