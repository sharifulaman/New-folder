import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/tokens.dart';
import '../../core/dates.dart';
import '../../core/goal_plan.dart';
import '../../core/goal_types.dart';
import '../../core/month_summary.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../widgets/amount_dialog.dart';
import '../../widgets/widgets.dart';
import 'goal_texts.dart';

/// 15 Goals. The goal you save for now, the ones that come next, and "December so far".
class GoalsPage extends ConsumerStatefulWidget {
  const GoalsPage({super.key});

  @override
  ConsumerState<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends ConsumerState<GoalsPage> {
  @override
  Widget build(BuildContext context) {
    final bangla = ref.watch(settingsStateProvider).bangla;
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final m = ref.watch(monthSummaryProvider);
    final settings = ref.read(settingsProvider);
    final active = goals.where((g) => g.finishedAt == null).toList();
    final done = goals.where((g) => g.finishedAt != null).toList();
    final now = ref.watch(nowProvider);
    final today = dayStart(now);
    final month = DateFormat('MMMM').format(toDhaka(now));

    GoalPlan plan(Goal g) => planFor(
          price: g.price,
          saved: g.saved,
          basePerDay: m.perDay,
          lessPerDay: settings.goalLess(g.id),
          enoughData: m.enoughData,
          today: today,
        );

    Future<void> open(String path) async {
      await context.push(path);
      if (mounted) setState(() {}); // a plan may have changed
    }

    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        PlainHeader(
          title: bangla ? 'লক্ষ্য' : 'Goals',
          bn: bangla ? null : 'লক্ষ্য',
          trailing: SoftButton(label: 'New goal', icon: Icons.add, onPressed: () => open('/goal/new')),
        ),
        if (active.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: EmptyState(title: 'No goals yet', text: 'Tap New goal to start saving for something.'),
          )
        else ...[
          _hero(context, active.first, plan(active.first), m, bangla, open),
          for (var i = 1; i < active.length; i++)
            GoalTile(
              icon: GoalType.fromId(active[i].type).icon,
              title: active[i].name,
              text: _nextText(active[i], plan(active[i]), active[i - 1]),
              amount: formatWhole(active[i].price, bangla: bangla),
              onTap: () => open('/goal/${active[i].id}'),
            ),
        ],
        SectionTitle('$month so far', section: Section.goals),
        StatTile(icon: Icons.arrow_downward, color: const Color(0xFF0B7A5E), label: 'Money in', bn: 'আয়', value: formatWhole(m.moneyIn, bangla: bangla)),
        StatTile(icon: Icons.arrow_upward, color: const Color(0xFFC9500F), label: 'Money out', bn: 'খরচ', value: formatWhole(m.moneyOut, bangla: bangla)),
        StatTile(
          icon: Icons.download_outlined,
          color: const Color(0xFF1B6FBF),
          label: 'Saved',
          bn: 'জমেছে',
          value: formatWhole(m.saved, bangla: bangla),
          valueColor: m.saved > 0 ? kPositiveText : null,
        ),
        StatTile(icon: Icons.trending_up, color: const Color(0xFF6B47D1), label: 'Saved a day', bn: 'দিনে গড়ে', value: formatWhole(m.perDay, bangla: bangla)),
        if (done.isNotEmpty) ...[
          const SectionTitle('Done', section: Section.goals),
          for (final g in done)
            GoalTile(icon: GoalType.fromId(g.type).icon, title: g.name, text: 'You got there. Well done!', amount: formatWhole(g.price, bangla: bangla)),
        ],
      ]),
    );
  }

  Widget _hero(BuildContext context, Goal g, GoalPlan p, MonthSummary m, bool bangla, Future<void> Function(String) open) {
    final percent = g.price <= 0 ? 0 : (g.saved * 100 ~/ g.price).clamp(0, 100);
    return GoalHeroCard(
      name: g.name,
      days: p.days,
      message: noDaysMessage(m),
      savedText: 'Tk ${formatWhole(g.saved, bangla: bangla)}',
      priceText: 'saved of ${formatWhole(g.price, bangla: bangla)}',
      percent: percent,
      addLabel: '+ Add savings',
      onTap: () => open('/goal/${g.id}'),
      onAdd: () async {
        final v = await askAmount(context, title: 'Add to ${g.name}', initial: 100000);
        if (v == null || v <= 0 || !context.mounted) return;
        final repo = ref.read(goalRepositoryProvider);
        final messenger = ScaffoldMessenger.of(context);
        final id = await repo.deposit(g.id, v);
        showUndoSnack(messenger, 'Added Tk ${formatWhole(v, bangla: bangla)} to ${g.name}', () => repo.undoDeposit(id));
      },
    );
  }

  String _nextText(Goal g, GoalPlan p, Goal before) {
    // Goals run one after another, so this one starts when the one before it is bought.
    final after = before.name.toLowerCase();
    return p.days == null ? 'Next, after the $after' : 'Next, ${p.days} days after the $after';
  }
}
