import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/tokens.dart';
import '../../data/category_repository.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// Manage custom categories: view, edit, delete.
class ManageCategoriesPage extends ConsumerWidget {
  const ManageCategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(allCategoriesProvider).value ?? AnyCategory.builtIn();
    final custom = all.where((c) => c.isCustom).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Categories', bangla: 'ক্যাটেগরি'),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 32), children: [
              const AppText.section('Built-in'),
              const SizedBox(height: 8),
              for (final c in all.where((c) => !c.isCustom))
                _Row(icon: c.icon, color: c.color, name: c.name, nameBn: c.nameBn),
              const SizedBox(height: 24),
              const AppText.section('Your categories'),
              const SizedBox(height: 8),
              if (custom.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: AppText.small('No custom categories yet. Add one from the + screen when adding an expense.', maxLines: 3),
                ),
              for (final c in custom)
                Dismissible(
                  key: ValueKey(c.customId),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    color: Colors.red,
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => ref.read(categoryRepositoryProvider).delete(c.customId!),
                  child: _Row(icon: c.icon, color: c.color, name: c.name, nameBn: c.nameBn),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.color, required this.name, required this.nameBn});
  final IconData icon;
  final Color color;
  final String name;
  final String nameBn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: Color.lerp(color, Colors.white, 0.85)!, borderRadius: BorderRadius.circular(kRadiusControl)),
          child: Icon(icon, color: Color.lerp(color, Colors.black, 0.2)!),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppText.name(name),
            if (nameBn.isNotEmpty) AppText.small(nameBn),
          ]),
        ),
      ]),
    );
  }
}
