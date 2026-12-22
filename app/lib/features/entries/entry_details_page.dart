import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/categories.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

final _entryProvider = StreamProvider.family<Entry?, int>(
    (ref, id) => ref.watch(entryRepositoryProvider).watchOne(id));

/// 11 Expense details. Edit, Not an expense, Delete with Undo.
class EntryDetailsPage extends ConsumerWidget {
  const EntryDetailsPage({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = ref.watch(_entryProvider(id)).value;
    final name = ref.watch(accountNameProvider);
    final bangla = ref.watch(settingsStateProvider).bangla;
    final c = context.colors;
    if (entry == null) {
      return const Scaffold(body: SafeArea(child: Column(children: [BackTitleBar(title: 'Details')])));
    }
    final cat = Category.fromId(entry.category);
    final repo = ref.read(entryRepositoryProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Details'),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(kPagePadding), children: [
              Row(children: [
                CategoryIconTile(cat, size: 56),
                const SizedBox(width: 14),
                Expanded(child: AppText.title(entry.title, maxLines: 2)),
              ]),
              const SizedBox(height: 16),
              AppText('Tk ${formatNumber(entry.amount, bangla: bangla)}', size: 46, weight: FontWeight.w700),
              if (entry.fee > 0) AppText.small('plus fee ${formatNumber(entry.fee, bangla: bangla)}'),
              const SizedBox(height: 16),
              LineItem('Type', switch (entry.kind) {
                EntryKind.expense => 'Spent',
                EntryKind.income => 'Received',
                EntryKind.transfer => 'Moved (not spending)',
              }),
              if (entry.kind != EntryKind.transfer) LineItem('Category', bangla ? cat.bn : cat.en),
              LineItem('Time', '${longDayLabel(entry.happenedAt)}, ${timeLabel(entry.happenedAt)}'),
              LineItem(entry.kind == EntryKind.transfer ? 'From' : 'Account', name(entry.accountId)),
              if (entry.toAccountId != null) LineItem('To', name(entry.toAccountId!)),
              LineItem('Added', sourceLabel(entry.source)),
              if (entry.rawText != null) ...[
                const SizedBox(height: 12),
                const AppText.section('Original SMS'),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: c.raised, borderRadius: BorderRadius.circular(kRadiusControl)),
                  child: AppText.small(entry.rawText!, maxLines: 12),
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(label: 'Edit', onPressed: () => context.push('/add?edit=${entry.id}')),
              const SizedBox(height: 12),
              if (entry.kind != EntryKind.transfer)
                PrimaryButton(
                  label: 'Not an expense',
                  secondary: true,
                  onPressed: () async {
                    // Moving your own money is not spending, so this becomes a transfer.
                    await repo.update(entry.copyWith(kind: EntryKind.transfer, needsCheck: false, toAccountId: const Value(null)));
                  },
                ),
              if (entry.kind != EntryKind.transfer) const SizedBox(height: 12),
              PrimaryButton(
                label: 'Delete',
                secondary: true,
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await repo.delete(entry.id);
                  if (context.mounted) context.pop();
                  showUndoSnack(messenger, 'Entry deleted', () => repo.restore(entry));
                },
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
