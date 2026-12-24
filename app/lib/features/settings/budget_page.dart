import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/categories.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

class BudgetPage extends ConsumerStatefulWidget {
  const BudgetPage({super.key});

  @override
  ConsumerState<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends ConsumerState<BudgetPage> {
  void _say(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(m)));

  Future<void> _edit(Category cat) async {
    final s = ref.read(settingsProvider);
    final current = s.categoryBudget(cat.name);
    final c = TextEditingController(text: current > 0 ? (current ~/ 100).toString() : '');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: AppText.section('${cat.en} budget'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Monthly limit in Tk (0 = no limit)', prefixText: '৳ '),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final v = int.tryParse(c.text) ?? 0;
              Navigator.pop(ctx, v * 100);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    await s.setCategoryBudget(cat.name, result);
    setState(() {});
    _say(result > 0 ? '${cat.en}: ${formatTk(result)}/month' : '${cat.en}: no limit');
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.read(settingsProvider);
    final bangla = ref.watch(settingsStateProvider).bangla;
    // Current month spending per category.
    final entries = ref.watch(allEntriesProvider).value ?? const [];
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month);
    final thisMonth = entries.where((e) => e.happenedAt.isAfter(monthStart) || e.happenedAt.isAtSameMomentAs(monthStart));
    final spent = <String, int>{};
    for (final e in thisMonth) {
      spent[e.category] = (spent[e.category] ?? 0) + e.amount;
    }

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Category budgets', bangla: 'ক্যাটাগরি বাজেট'),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              const HintLine('Set a monthly spending limit for each category. You will see a warning when you are close.'),
              for (final cat in Category.values)
                _BudgetRow(
                  cat: cat,
                  bangla: bangla,
                  budget: s.categoryBudget(cat.name),
                  spent: spent[cat.name] ?? 0,
                  onTap: () => _edit(cat),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({required this.cat, required this.bangla, required this.budget, required this.spent, required this.onTap});
  final Category cat;
  final bool bangla;
  final int budget;
  final int spent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final over = budget > 0 && spent >= budget;
    final near = budget > 0 && spent >= budget * 0.8 && !over;
    return ListTile(
      leading: Icon(cat.icon, color: cat.solid),
      title: Text(bangla ? cat.bn : cat.en),
      subtitle: budget > 0
          ? Text(
              '${formatTk(spent)} / ${formatTk(budget)}',
              style: TextStyle(color: over ? Colors.red : near ? Colors.orange : null),
            )
          : const Text('No limit'),
      trailing: const Icon(Icons.edit_outlined, size: 18),
      onTap: onTap,
    );
  }
}
