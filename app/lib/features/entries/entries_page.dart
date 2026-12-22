import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../core/money_rules.dart';
import '../../data/entry_repository.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// 10 All entries. Search, filters, grouped by day with a total.
class EntriesPage extends ConsumerStatefulWidget {
  const EntriesPage({super.key});

  @override
  ConsumerState<EntriesPage> createState() => _EntriesPageState();
}

class _EntriesPageState extends ConsumerState<EntriesPage> {
  String _query = '';
  int _filter = 0;

  static const _filters = ['All', 'Spent', 'Received', 'Moved'];

  @override
  Widget build(BuildContext context) {
    final bangla = ref.watch(settingsStateProvider).bangla;
    final name = ref.watch(accountNameProvider);
    final all = ref.watch(allEntriesProvider).value ?? const [];
    final shown = filterEntries(all,
        filter: EntryFilter.values[_filter], query: _query, accountName: name);
    final groups = groupByDay(shown).entries.toList();

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'All entries'),
          SearchBox(hint: 'Search shop, amount or bank', onChanged: (v) => setState(() => _query = v)),
          const SizedBox(height: 8),
          FilterChips(labels: _filters, index: _filter, onChanged: (i) => setState(() => _filter = i)),
          Expanded(
            child: shown.isEmpty
                ? const EmptyState(title: 'Nothing here', text: 'No entries match.')
                : ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                    for (final g in groups) ...[
                      SectionTitle(
                        dayGroupLabel(g.key),
                        trailingText: spentOf(g.value) == 0 ? null : 'Spent ${formatNumber(spentOf(g.value), bangla: bangla)}',
                      ),
                      for (final e in g.value)
                        EntryTile(
                          entry: e,
                          accountName: name(e.accountId),
                          bangla: bangla,
                          onTap: () => context.push('/entry/${e.id}'),
                        ),
                    ],
                  ]),
          ),
        ]),
      ),
    );
  }
}
