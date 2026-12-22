import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../data/banks.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// 03 Choose accounts. Banks and wallets from banks.json, with search and filters.
class ChooseAccountsPage extends ConsumerStatefulWidget {
  const ChooseAccountsPage({super.key, this.onboarding = false});

  /// True on first start. False when opened from Settings or Accounts.
  final bool onboarding;

  @override
  ConsumerState<ChooseAccountsPage> createState() => _ChooseAccountsPageState();
}

class _ChooseAccountsPageState extends ConsumerState<ChooseAccountsPage> {
  final _picked = <String>{};
  String _query = '';
  int _filter = 0;

  static const _filters = ['All', 'Wallets', 'Banks', 'Islamic'];

  bool _matchFilter(Bank b) => switch (_filter) {
        1 => b.kind == BankKind.wallet,
        2 => b.kind == BankKind.bank,
        3 => b.kind == BankKind.islamicBank,
        _ => true,
      };

  bool _matchQuery(Bank b) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return b.name.toLowerCase().contains(q) || b.letters.toLowerCase().contains(q) || b.id.contains(q);
  }

  Future<void> _done(List<Bank> all) async {
    final chosen = all.where((b) => _picked.contains(b.id));
    await ref.read(accountRepositoryProvider).addBanks(chosen);
    if (widget.onboarding) {
      await ref.read(settingsStateProvider.notifier).finishOnboarding();
      if (mounted) context.go('/allow-sms?onboarding=1');
    } else if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final banks = ref.watch(banksProvider).value ?? const <Bank>[];
    final shown = banks.where((b) => _matchFilter(b) && _matchQuery(b)).toList();
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          BackTitleBar(
            title: 'Choose accounts',
            onBack: widget.onboarding ? () => context.go('/welcome') : null,
          ),
          const SizedBox(height: 4),
          SearchBox(hint: 'Search bank or wallet', onChanged: (v) => setState(() => _query = v)),
          const SizedBox(height: 8),
          FilterChips(labels: _filters, index: _filter, onChanged: (i) => setState(() => _filter = i)),
          Expanded(
            child: ListView.builder(
              itemCount: shown.length,
              itemBuilder: (_, i) {
                final b = shown[i];
                final on = _picked.contains(b.id);
                return InkWell(
                  onTap: () => setState(() => on ? _picked.remove(b.id) : _picked.add(b.id)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: kPagePadding, vertical: 6),
                    child: Row(children: [
                      BankLogo(b, size: 52),
                      const SizedBox(width: 14),
                      Expanded(child: AppText.name(b.name)),
                      Icon(on ? Icons.check_circle : Icons.circle_outlined,
                          size: 28, color: on ? Section.today.main : c.line),
                    ]),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(kPagePadding),
            child: Column(children: [
              PrimaryButton(
                label: _picked.isEmpty ? 'Use Cash only' : 'Continue (${_picked.length})',
                onPressed: () => _done(banks),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
