import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/tokens.dart';
import '../core/categories.dart';
import '../data/category_repository.dart';
import '../data/providers.dart';
import 'app_text.dart';

/// The 8 category buttons, 4 in a row. The chosen one gets a coloured border.
/// When [showCustom] is true (default), also shows user-created categories and an "+" button.
class CategoryGrid extends ConsumerWidget {
  const CategoryGrid({super.key, required this.selected, required this.onSelect, this.bangla = false, this.selectedKey, this.onSelectKey, this.showCustom = true});
  final Category? selected;
  final ValueChanged<Category> onSelect;
  final bool bangla;
  /// For custom categories: the key string ("custom_<id>").
  final String? selectedKey;
  /// Called when a custom category is tapped.
  final ValueChanged<AnyCategory>? onSelectKey;
  final bool showCustom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final custom = showCustom ? (ref.watch(allCategoriesProvider).value ?? AnyCategory.builtIn()) : AnyCategory.builtIn();
    final builtIn = custom.where((c) => !c.isCustom).toList();
    final userMade = custom.where((c) => c.isCustom).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.12,
        children: [
          for (final ac in builtIn)
            _tile(ac, ac.key == (selected?.name ?? selectedKey)),
          for (final ac in userMade)
            _tile(ac, ac.key == selectedKey),
          if (showCustom)
            _addButton(context),
        ],
      ),
    );
  }

  Widget _tile(AnyCategory ac, bool isSelected) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: ac.name,
      child: GestureDetector(
        onTap: () {
          if (ac.isCustom) {
            onSelectKey?.call(ac);
          } else {
            onSelect(Category.fromId(ac.key));
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: ac.tint,
            borderRadius: BorderRadius.circular(kRadiusCard),
            border: Border.all(color: isSelected ? ac.iconColor : Colors.transparent, width: 3),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(ac.icon, size: 26, color: ac.iconColor),
            const SizedBox(height: 4),
            AppText(ac.label(bangla), size: TextSizes.smallest, weight: FontWeight.w700, color: ac.iconColor, maxLines: 1),
          ]),
        ),
      ),
    );
  }

  Widget _addButton(BuildContext context) {
    final c = Theme.of(context);
    return GestureDetector(
      onTap: () => _showAddCategory(context),
      child: Container(
        decoration: BoxDecoration(
          color: c.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(kRadiusCard),
          border: Border.all(color: Colors.transparent, width: 3),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.add, size: 26, color: c.colorScheme.onSurface.withValues(alpha: 0.5)),
          const SizedBox(height: 4),
          AppText(bangla ? 'নতুন' : 'New', size: TextSizes.smallest, weight: FontWeight.w700, color: c.colorScheme.onSurface.withValues(alpha: 0.5)),
        ]),
      ),
    );
  }

  static Future<void> _showAddCategory(BuildContext context) async {
    final nameCtl = TextEditingController();
    final bnCtl = TextEditingController();
    var selectedColor = const Color(0xFF5B2BC9);
    var selectedIcon = 'label_outlined';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const AppText.section('New category'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: nameCtl, decoration: const InputDecoration(labelText: 'Name (English)'), autofocus: true),
              const SizedBox(height: 8),
              TextField(controller: bnCtl, decoration: const InputDecoration(labelText: 'নাম (বাংলা)', hintText: 'Optional')),
              const SizedBox(height: 16),
              const AppText.small('Icon'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in kCategoryIcons.entries)
                  GestureDetector(
                    onTap: () => setLocal(() => selectedIcon = e.key),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: selectedIcon == e.key ? selectedColor.withValues(alpha: 0.2) : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: selectedIcon == e.key ? selectedColor : Colors.transparent, width: 2),
                      ),
                      child: Icon(e.value, size: 22, color: selectedIcon == e.key ? selectedColor : null),
                    ),
                  ),
              ]),
              const SizedBox(height: 16),
              const AppText.small('Colour'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in _presetColors)
                  GestureDetector(
                    onTap: () => setLocal(() => selectedColor = c),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(color: selectedColor == c ? Colors.white : Colors.transparent, width: 3),
                      ),
                    ),
                  ),
              ]),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                if (nameCtl.text.trim().isEmpty) return;
                // We pass back the data; the caller saves it.
                Navigator.pop(ctx, (nameCtl.text.trim(), bnCtl.text.trim(), selectedIcon, selectedColor.value));
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    ).then((result) async {
      if (result == null || result is! (String, String, String, int)) return;
      final (name, nameBn, icon, color) = result;
      // Use ProviderScope.containerOf to get the ref from the context.
      final container = ProviderScope.containerOf(context);
      await container.read(categoryRepositoryProvider).add(name: name, nameBn: nameBn, icon: icon, color: color);
    });
  }

  static const _presetColors = [
    Color(0xFF5B2BC9), Color(0xFF0B6B50), Color(0xFFB0145A), Color(0xFFC2410C),
    Color(0xFF1B6FBF), Color(0xFFC9500F), Color(0xFF0B7A5E), Color(0xFF6B47D1),
    Color(0xFFC42873), Color(0xFFA61B1B), Color(0xFF0B5F52), Color(0xFF3B4560),
    Color(0xFF2563EB), Color(0xFF7C3AED), Color(0xFFDB2777), Color(0xFF059669),
  ];
}
