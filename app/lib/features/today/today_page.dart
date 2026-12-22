import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// 05 Today. Left to spend today, wallet, status and today's entries.
class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(todaySummaryProvider);
    final bangla = ref.watch(settingsStateProvider).bangla;
    final entries = ref.watch(todayEntriesProvider).value ?? const [];
    final checks = ref.watch(checkCountProvider).value ?? 0;
    final accountName = ref.watch(accountNameProvider);

    return SectionPage(
      section: Section.today,
      title: bangla ? 'আজ' : 'Today',
      subtitle: longDayLabel(DateTime.now()),
      actions: [
        RoundIconButton(icon: Icons.shield_outlined, label: 'Card vault', onPressed: () => context.push('/vault')),
        RoundIconButton(icon: Icons.tune, label: 'Settings', onPressed: () => context.push('/settings')),
      ],
      hero: Column(children: [
        Row(children: [
          WalletPicture(leftPaisa: s.left, width: 170),
          const SizedBox(width: 12),
          Expanded(child: _BigNumber(left: s.left, bangla: bangla)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: _Stat(label: bangla ? 'খরচ' : 'Spent', value: formatNumber(s.spent, bangla: bangla), alignEnd: false)))),
          Flexible(flex: 2, child: FittedBox(fit: BoxFit.scaleDown, child: StatusPill(s.status, bangla: bangla))),
          Expanded(child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, child: _Stat(label: bangla ? 'দৈনিক সীমা' : 'Daily limit', value: formatNumber(s.limit, bangla: bangla), alignEnd: true)))),
        ]),
      ]),
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        if (checks > 0)
          NoticeCard(
            title: '$checks messages to check',
            text: 'I was not sure what these were for',
            onTap: () => context.push('/check'),
          ),
        SectionTitle('Spent today', right: 'See all', onRight: () => context.push('/entries')),
        if (entries.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: EmptyState(title: 'No spending yet today', text: 'Tap + to add your first one.'),
          )
        else
          for (final e in entries)
            EntryTile(
              entry: e,
              accountName: accountName(e.accountId),
              bangla: bangla,
              onTap: () => context.push('/entry/${e.id}'),
            ),
      ]),
    );
  }
}

class _BigNumber extends StatelessWidget {
  const _BigNumber({required this.left, required this.bangla});
  final int left;
  final bool bangla;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          AppText(bangla ? '৳' : 'Tk', size: TextSizes.sectionTitle + 4, weight: FontWeight.w700, color: Colors.white),
          const SizedBox(width: 4),
          AppText(formatNumber(left < 0 ? -left : left, bangla: bangla),
              size: 56, weight: FontWeight.w700, color: Colors.white),
        ]),
      ),
      AppText(
        left < 0 ? (bangla ? 'সীমার বেশি খরচ' : 'over your limit today') : (bangla ? 'আজ খরচ করা যাবে' : 'left to spend today'),
        size: TextSizes.small,
        color: Section.today.paleText,
        maxLines: 2,
      ),
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.alignEnd});
  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        AppText(label, size: TextSizes.smallest, color: Section.today.paleText),
        AppText(value, size: TextSizes.sectionTitle, weight: FontWeight.w700, color: Colors.white),
      ],
    );
  }
}
