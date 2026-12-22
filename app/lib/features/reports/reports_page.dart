import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/money.dart';
import '../../core/report_math.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// 12 Reports: Day / Week / Month, coloured bars, tap a bar, where the money went.
class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  ReportPeriod _period = ReportPeriod.week;
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bangla = ref.watch(settingsStateProvider).bangla;
    final all = ref.watch(allEntriesProvider).value ?? const [];
    final r = buildReport(all, _period, ref.watch(nowProvider));
    final bar = _selected == null || _selected! >= r.bars.length ? null : r.bars[_selected!];

    final total = bar?.total ?? r.total;
    final rows = bar == null ? r.categories : sortedCategories(bar.byCategory);
    final biggest = rows.isEmpty ? 1 : rows.first.value;

    return SectionPage(
      section: Section.reports,
      title: bangla ? 'রিপোর্ট' : 'Reports',
      actions: [
        HeroButton(label: 'PDF', icon: Icons.description_outlined, yellow: true, onPressed: () => context.push('/pdf')),
        HeroButton(label: 'All entries', onPressed: () => context.push('/entries')),
      ],
      hero: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        HeroTabs(
          trackColor: c.isBlack ? Colors.white12 : Section.reports.dark,
          labels: const ['Day', 'Week', 'Month'],
          index: _period.index,
          onChanged: (i) => setState(() {
            _period = ReportPeriod.values[i];
            _selected = null;
          }),
        ),
        const SizedBox(height: 12),
        AppText(bar == null ? r.rangeLabel : '${bar.label} only', size: TextSizes.small, color: Section.reports.paleText),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AppText('${bangla ? '৳' : 'Tk'} ${formatWhole(total, bangla: bangla)}',
                  size: 46, weight: FontWeight.w700, color: Colors.white),
            ),
          ),
          if (_pill(r, bar, total, bangla) case final p?) p,
        ]),
      ]),
      child: ListView(padding: const EdgeInsets.only(top: 16, bottom: 24), children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
          child: StackedBarChart(
            bars: r.bars,
            selected: bar == null ? null : _selected,
            onSelect: (i) => setState(() => _selected = i),
            bangla: bangla,
          ),
        ),
        SectionTitle(bar == null ? 'Where it went' : 'Where it went, ${bar.label}', section: Section.reports),
        if (rows.isEmpty)
          const EmptyState(title: 'No spending here', text: 'Nothing was spent in this time.')
        else
          for (final row in rows)
            CategoryBarRow(
              category: row.key,
              paisa: row.value,
              share: row.value / total,
              bar: row.value / biggest,
              bangla: bangla,
            ),
      ]),
    );
  }

  Widget? _pill(ReportData r, ReportBar? bar, int total, bool bangla) {
    if (bar != null) {
      if (r.total == 0) return null;
      return HeroPill('${(bar.total * 100 / r.total).round()}% of total');
    }
    if (_period == ReportPeriod.month && r.moneyIn > 0 && r.saved > 0) {
      return HeroPill('Saved ${formatWhole(r.saved, bangla: bangla)}');
    }
    final change = r.changePercent;
    if (change == null) return null;
    if (change == 0) return const HeroPill('Same as before');
    return change < 0 ? HeroPill('${-change}% less') : HeroPill('$change% more', color: kYellow);
  }
}
