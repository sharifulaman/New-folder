import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/categories.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// Settings page to customise the colour of each spending category (bar chart, icons, etc).
class CategoryColoursPage extends ConsumerStatefulWidget {
  const CategoryColoursPage({super.key});

  @override
  ConsumerState<CategoryColoursPage> createState() => _CategoryColoursPageState();
}

class _CategoryColoursPageState extends ConsumerState<CategoryColoursPage> {
  late List<Color> _colors = List.of(CategoryColours.current());
  int _sel = 0;
  bool _saved = false;

  static const _palette = <(String, Color)>[
    ('Blue', Color(0xFF1B6FBF)),
    ('Orange', Color(0xFFC9500F)),
    ('Teal', Color(0xFF0B7A5E)),
    ('Purple', Color(0xFF6B47D1)),
    ('Pink', Color(0xFFC42873)),
    ('Red', Color(0xFFA61B1B)),
    ('Green', Color(0xFF0B5F52)),
    ('Grey', Color(0xFF3B4560)),
    ('Sky', Color(0xFF1499B8)),
    ('Amber', Color(0xFFC79A00)),
    ('Indigo', Color(0xFF3B62E8)),
    ('Rose', Color(0xFFD92B8C)),
  ];

  void _pick(Color c) => setState(() {
    _colors[_sel] = c;
    _saved = false;
  });

  Future<void> _save() async {
    final encoded = CategoryColours.encode(_colors);
    CategoryColours.applyCustom(encoded);
    await ref.read(settingsProvider).setCategoryColours(encoded);
    if (mounted) setState(() => _saved = true);
  }

  void _reset() => setState(() {
    _colors = List.of(CategoryColours.defaults());
    _saved = false;
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Chart colours', bangla: 'চার্টের রঙ'),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 16), children: [
              // Category tiles
              for (var i = 0; i < Category.values.length; i++)
                _CategoryTile(
                  category: Category.values[i],
                  color: _colors[i],
                  selected: _sel == i,
                  onTap: () => setState(() => _sel = i),
                ),
              const SizedBox(height: 20),
              // Colour picker for selected category
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: c.raised, borderRadius: BorderRadius.circular(kRadiusCard + 6)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(color: _colors[_sel], borderRadius: BorderRadius.circular(13)),
                      child: Icon(Category.values[_sel].icon, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: TitleWithBangla(
                      Category.values[_sel].en,
                      Category.values[_sel].bn,
                    )),
                  ]),
                  const SizedBox(height: 16),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    for (final (name, color) in _palette)
                      GestureDetector(
                        onTap: () => _pick(color),
                        child: Tooltip(
                          message: name,
                          child: Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: _colors[_sel].value == color.value
                                  ? Border.all(color: Colors.white, width: 3)
                                  : null,
                            ),
                          ),
                        ),
                      ),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _reset,
                  child: AppText.small('Reset to default · ডিফল্ট'),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPagePadding, 4, kPagePadding, 16),
            child: PrimaryButton(
              label: _saved ? 'Saved!' : 'Save · সেভ করুন',
              color: _colors[_sel],
              onPressed: _save,
            ),
          ),
        ]),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.color, required this.selected, required this.onTap});
  final Category category;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : c.raised,
          borderRadius: BorderRadius.circular(kRadiusCard),
          border: selected ? Border.all(color: color, width: 2) : null,
        ),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
            child: Icon(category.icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: TitleWithBangla(category.en, category.bn, small: true)),
          Container(width: 24, height: 24, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        ]),
      ),
    );
  }
}
