import 'package:flutter/material.dart' hide Card;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../core/card_format.dart';
import '../../data/banks.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../vault/platform_guards.dart';
import '../../vault/vault_lock.dart';
import '../../widgets/widgets.dart';

/// 19 My cards: the card, Show number, Copy number, Next card, dates, helpline.
class MyCardsView extends ConsumerStatefulWidget {
  const MyCardsView({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  ConsumerState<MyCardsView> createState() => _MyCardsViewState();
}

class _MyCardsViewState extends ConsumerState<MyCardsView> {
  int _index = 0;
  String? _shown; // the full number, only while "Show number" is on

  Future<void> _toggleShow(Card c) async {
    if (_shown != null) return setState(() => _shown = null);
    final n = await ref.read(cardRepositoryProvider).number(c);
    if (mounted) setState(() => _shown = n);
  }

  Future<void> _copy(Card c) async {
    final n = await ref.read(cardRepositoryProvider).number(c);
    if (n == null) return;
    await ref.read(sensitiveClipboardProvider).copy(n);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          behavior: SnackBarBehavior.floating, content: Text('Number copied. It is removed from the clipboard in 30 seconds.')));
    }
  }

  Future<void> _add() async {
    final lock = ref.read(vaultLockProvider.notifier)..pause();
    await context.push('/vault/add');
    lock.resume();
  }

  Future<void> _remove(Card c) async {
    final lock = ref.read(vaultLockProvider.notifier)..pause();
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const AppText.section('Remove this card?'),
        content: const AppText.body('The number is deleted from this phone. You cannot undo this.', maxLines: 3),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove')),
        ],
      ),
    );
    lock.resume();
    if (yes == true) {
      await ref.read(cardRepositoryProvider).delete(c);
      if (mounted) setState(() => _index = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = ref.watch(cardsProvider).value ?? const <Card>[];
    final banks = {for (final b in ref.watch(banksProvider).value ?? const <Bank>[]) b.id: b};
    final reduce = MediaQuery.disableAnimationsOf(context);
    final i = cards.isEmpty ? 0 : _index % cards.length;
    final card = cards.isEmpty ? null : cards[i];
    final next = cards.length > 1 ? cards[(i + 1) % cards.length] : null;

    Widget face(Card c, {String? number}) => CardFace(
          bank: banks[c.bankId],
          isCredit: c.type == 'credit',
          network: c.network,
          last4: c.last4,
          name: c.nameOnCard,
          expiry: c.expiry,
          shownNumber: number,
        );

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 8),
        child: Row(children: [
          RoundIconButton(icon: Icons.chevron_left, label: 'Back', onPressed: widget.onClose),
          const SizedBox(width: 16),
          const Expanded(child: AppText.title('My cards', color: Colors.white)),
          HeroButton(label: 'Add', icon: Icons.add, onPressed: _add),
          const SizedBox(width: 8),
          RoundIconButton(icon: Icons.lock_outline, label: 'Lock the vault', onPressed: () => ref.read(vaultLockProvider.notifier).lock()),
        ]),
      ),
      Expanded(
        child: card == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const AppText('No cards yet', size: TextSizes.sectionTitle, weight: FontWeight.w700, color: Colors.white),
                    const SizedBox(height: 8),
                    const AppText.body('Add a card to keep its number safe on this phone.', color: Colors.white70, align: TextAlign.center, maxLines: 3),
                    const SizedBox(height: 20),
                    HeroButton(label: 'Add a card', yellow: true, onPressed: _add),
                  ]),
                ),
              )
            : ListView(padding: const EdgeInsets.symmetric(horizontal: kPagePadding), children: [
                const SizedBox(height: 8),
                Stack(children: [
                  if (next != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14, left: 14, right: 14),
                      child: Opacity(opacity: 0.6, child: face(next)),
                    ),
                  Padding(
                    padding: EdgeInsets.only(top: next == null ? 0 : 0, bottom: next == null ? 0 : 0),
                    child: AnimatedSwitcher(
                      duration: reduce ? Duration.zero : const Duration(milliseconds: 450),
                      transitionBuilder: (child, anim) => SlideTransition(
                        position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(anim),
                        child: child,
                      ),
                      child: KeyedSubtree(key: ValueKey(card.id), child: face(card, number: _shown)),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                Center(
                  child: AppText.name(
                    '${banks[card.bankId]?.name ?? card.bankId} ${card.type} card',
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: HeroButton(label: _shown == null ? 'Show number' : 'Hide number', onPressed: () => _toggleShow(card), expand: true)),
                  const SizedBox(width: 8),
                  Expanded(child: HeroButton(label: 'Copy number', yellow: true, onPressed: () => _copy(card), expand: true)),
                  if (next != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                        child: HeroButton(
                            label: 'Next card',
                            expand: true,
                            onPressed: () => setState(() {
                                  _index = i + 1;
                                  _shown = null;
                                }))),
                  ],
                ]),
                const SizedBox(height: 12),
                if (card.type == 'credit') ...[
                  LineItem('Bill date', card.billDay == null ? 'Not set' : dayOrdinal(card.billDay!), dark: true),
                  LineItem('Pay before', card.payDay == null ? 'Not set' : dayOrdinal(card.payDay!), dark: true),
                ],
                LineItem('Lost card helpline', card.helpline ?? 'Not set', dark: true),
                const SizedBox(height: 8),
                TextButton(onPressed: () => _remove(card), child: const Text('Remove this card', style: TextStyle(color: Colors.white54))),
                const SizedBox(height: 8),
                const AppText.small('CVV, PIN and OTP are never kept here.', color: Colors.white70, align: TextAlign.center, maxLines: 2),
                const SizedBox(height: 24),
              ]),
      ),
    ]);
  }
}
