import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/theme_mix.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// 21 App colours: 5 ready themes, or your own colour for each page.
/// Every colour comes from mixColor(), so white text always stays readable.
class AppColoursPage extends ConsumerStatefulWidget {
  const AppColoursPage({super.key});

  @override
  ConsumerState<AppColoursPage> createState() => _AppColoursPageState();
}

class _AppColoursPageState extends ConsumerState<AppColoursPage> {
  static const _names = ['Today', 'Reports', 'Accounts', 'Goals'];
  static const _icons = [Icons.home_outlined, Icons.bar_chart_rounded, Icons.account_balance_wallet_outlined, Icons.flag_outlined];

  late List<HueDark> _colours;
  late int _preset; // 0-4, or -1 = own colours
  int _sel = 0;
  bool _all = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _colours = parseThemeColours(s.themeColours) ?? readyThemes[0].colours;
    _preset = s.themeColours.isEmpty ? 0 : s.themePreset;
  }

  /// Colourful = the exact design colours.
  Color _colourOf(int i) => _preset == 0 ? Section.values[i].designMain : mixColor(_colours[i]);

  void _put(HueDark v) => setState(() {
        _colours = [for (var i = 0; i < 4; i++) _all || i == _sel ? v : _colours[i]];
        _preset = -1;
        _saved = false;
      });

  Future<void> _save() async {
    await ref.read(settingsStateProvider.notifier).setTheme(_preset == 0 ? null : _colours, _preset);
    repaintWholeApp();
    if (mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bangla = ref.watch(settingsStateProvider).bangla;
    final cur = _colours[_sel];
    final current = _colourOf(_sel);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'App colours', bangla: 'অ্যাপের রঙ'),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(children: [
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: SectionPreviewTile(
                        color: _colourOf(i),
                        icon: _icons[i],
                        label: _names[i],
                        selected: _all || i == _sel,
                        onTap: () => setState(() => _sel = i),
                      ),
                    ),
                  ],
                ]),
              ),
              const SectionTitle('Ready themes', bangla: 'তৈরি থিম'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (var i = 0; i < readyThemes.length; i++)
                    Expanded(child: QuadrantCircle(
                      colors: i == 0 ? [for (var s = 0; s < 4; s++) Section.values[s].designMain] : readyThemes[i].colours.map(mixColor).toList(),
                      label: bangla ? readyThemes[i].nameBn : readyThemes[i].name,
                      selected: _preset == i,
                      onTap: () => setState(() {
                        _colours = readyThemes[i].colours;
                        _preset = i;
                        _all = false;
                        _saved = false;
                      }),
                    )),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  decoration: BoxDecoration(color: c.raised, borderRadius: BorderRadius.circular(26)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: current, borderRadius: BorderRadius.circular(13)),
                        child: const Icon(Icons.water_drop_outlined, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const TitleWithBangla('Your own colour', 'নিজের রঙ'),
                          AppText.small(_all ? 'For all pages' : 'For the ${_names[_sel]} page'),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      for (final d in colourDots)
                        ColourDot(color: mixColor(d.$2), label: d.$1, selected: _preset != 0 && d.$2 == cur, onTap: () => _put(d.$2)),
                    ]),
                    const SizedBox(height: 14),
                    const TitleWithBangla('Colour', 'রঙ', small: true),
                    GradientSlider(
                      label: 'Colour',
                      value: cur.h,
                      max: 359,
                      knob: current,
                      colors: const [Color(0xFFE03030), Color(0xFFC79A00), Color(0xFF2FA84F), Color(0xFF1499B8), Color(0xFF3B62E8), Color(0xFF9A3BE0), Color(0xFFD92B8C), Color(0xFFE03030)],
                      onChanged: (h) => _put(HueDark(h, cur.k)),
                    ),
                    const SizedBox(height: 8),
                    const TitleWithBangla('Light to dark', 'হালকা থেকে গাঢ়', small: true),
                    GradientSlider(
                      label: 'Light to dark',
                      value: cur.k,
                      max: 100,
                      knob: current,
                      colors: [mixColor(HueDark(cur.h, 0)), mixColor(HueDark(cur.h, 50)), mixColor(HueDark(cur.h, 100))],
                      onChanged: (k) => _put(HueDark(cur.h, k)),
                    ),
                    Row(children: [
                      const Expanded(child: TitleWithBangla('Same colour everywhere', 'সব এক রঙ', small: true)),
                      Switch(
                        value: _all,
                        activeTrackColor: current,
                        onChanged: (v) => setState(() {
                          _all = v;
                          if (v) {
                            _colours = List.filled(4, _colours[_sel]);
                            _preset = -1;
                          }
                          _saved = false;
                        }),
                      ),
                    ]),
                  ]),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: PrimaryButton(
              label: _saved ? 'Saved!' : 'Save my theme · সেভ করুন',
              color: current,
              onPressed: _save,
            ),
          ),
        ]),
      ),
    );
  }
}
