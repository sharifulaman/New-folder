import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/categories.dart';
import '../../core/words.dart';
import '../../app/tokens.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';
import '../../data/tables.dart' show AccountKind;
import '../../email/gmail_reader.dart';
import '../../platform/phone_schedule.dart';
import '../../update/update_service.dart';
import '../../vault/platform_guards.dart';
import '../../vault/vault_passcode.dart';
import '../../widgets/widgets.dart';

/// Daily limit goes up and down by Tk 100 with the − and + buttons.
const _limitStep = 10000;

/// 20 Settings.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  void _say(BuildContext context, String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: AppText.body(m, color: Colors.white)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsStateProvider);
    final ctl = ref.read(settingsStateProvider.notifier);
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final connected = accounts.where((a) => a.kind != AccountKind.cash).length;
    final update = ref.watch(availableUpdateProvider).value;
    final vault = ref.watch(vaultLockSetupProvider).value;

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const BackTitleBar(title: 'Settings', bangla: 'সেটিংস'),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 32), children: [
              _LimitCard(
                paisa: s.dailyLimit,
                bangla: s.bangla,
                onEdit: () async {
                  final v = await askAmount(context, title: 'Daily limit', initial: s.dailyLimit);
                  if (v != null) await ctl.setDailyLimit(v);
                },
                onMinus: s.dailyLimit > _limitStep ? () => ctl.setDailyLimit(s.dailyLimit - _limitStep) : null,
                onPlus: () => ctl.setDailyLimit(s.dailyLimit + _limitStep),
              ),
              const SizedBox(height: 20),
              const TitleWithBangla('Language', 'ভাষা'),
              const SizedBox(height: 8),
              SegmentedTabs(
                labels: const ['English', 'বাংলা'],
                index: s.bangla ? 1 : 0,
                onChanged: (i) => ctl.setLanguage(i == 1 ? 'bn' : 'en'),
              ),
              const SizedBox(height: 16),
              const TitleWithBangla('Look', 'চেহারা'),
              const SizedBox(height: 8),
              SegmentedTabs(
                labels: const ['Auto', 'Light', 'Dark', 'Black'],
                index: Look.values.indexOf(s.look),
                onChanged: (i) => ctl.setLook(Look.values[i]),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: _PictureTile(
                    en: 'App colours',
                    bn: 'অ্যাপের রঙ',
                    picture: _FourDots([for (final x in Section.values.take(4)) x.main]),
                    onTap: () => context.push('/settings/colours'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PictureTile(
                    en: 'App icon',
                    bn: 'আইকন',
                    picture: AppIconTile.of(s.appIcon, size: 44),
                    onTap: () => context.push('/settings/icon'),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              _PictureTile(
                en: 'Chart colours',
                bn: 'চার্টের রঙ',
                picture: _FourDots([for (final c in Category.values.take(4)) c.solid]),
                onTap: () => context.push('/settings/chart-colours'),
              ),
              const SizedBox(height: 24),
              const TitleWithBangla('Reading and reminders', 'পড়া ও মনে করানো'),
              const SizedBox(height: 8),
              _SwitchRow(
                icon: Icons.sms_outlined,
                title: 'Read bank SMS',
                text: s.smsOn ? '$connected accounts connected' : 'Off',
                value: s.smsOn,
                onChanged: (on) async {
                  if (on) {
                    context.push('/allow-sms');
                  } else {
                    await ctl.setSmsOn(false);
                    await ref.read(smsSyncProvider).stop();
                  }
                },
              ),
              _EmailRow(onMessage: (m) => _say(context, m)),
              _SwitchRow(
                icon: Icons.notifications_none,
                title: 'Nightly summary',
                text: 'Every day at 10:00 PM',
                value: s.nightlySummary,
                onChanged: (on) async {
                  final phone = ref.read(phoneScheduleProvider);
                  if (on && !await phone.askNotifications()) {
                    if (context.mounted) _say(context, 'Please allow notifications for Takzo in phone settings.');
                    return;
                  }
                  await phone.setNightlySummary(on);
                  await ctl.setNightlySummary(on);
                },
              ),
              const SizedBox(height: 16),
              const TitleWithBangla('Card vault lock', 'কার্ড ভল্টের তালা'),
              const SizedBox(height: 8),
              _LinkRow(
                icon: Icons.pin_outlined,
                title: vault?.passcodeSet == true ? 'Change passcode' : 'Make a passcode',
                onTap: () => context.push('/settings/passcode'),
              ),
              // Shown only when a fingerprint is set up on this phone.
              if (vault != null && vault.phoneHasFingerprint)
                _SwitchRow(
                  icon: Icons.fingerprint,
                  title: 'Open with fingerprint',
                  text: vault.passcodeSet ? 'Passcode still works' : 'Make a passcode first',
                  value: vault.fingerprintOn,
                  onChanged: (on) async {
                    final p = ref.read(vaultPasscodeProvider);
                    if (on) {
                      if (!vault.passcodeSet) return _say(context, 'Make a vault passcode first. It is the backup when the finger does not work.');
                      if (!await ref.read(deviceAuthProvider).authenticate('Turn on fingerprint for the vault', fingerprintOnly: true)) return;
                    }
                    await p.setFingerprintOn(on);
                    ref.invalidate(vaultLockSetupProvider);
                  },
                ),
              const SizedBox(height: 16),
              const TitleWithBangla('Your data', 'আপনার তথ্য'),
              const SizedBox(height: 8),
              _LinkRow(icon: Icons.category_outlined, title: 'Categories', onTap: () => context.push('/settings/categories')),
              _LinkRow(icon: Icons.account_balance_wallet_outlined, title: 'Category budgets', onTap: () => context.push('/settings/budgets')),
              _LinkRow(icon: Icons.smart_toy_outlined, title: 'Ask Takzo (AI)', onTap: () => context.push('/assistant')),
              _LinkRow(icon: Icons.account_balance_outlined, title: 'Banks and wallets', onTap: () => context.push('/choose-accounts')),
              _LinkRow(icon: Icons.download_outlined, title: 'Save a locked backup', onTap: () => context.push('/settings/backup')),
              _LinkRow(
                icon: Icons.system_update_outlined,
                title: 'App update',
                pill: update == null ? null : '${update.version} is ready',
                onTap: () => context.push('/settings/update'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _LimitCard extends StatelessWidget {
  const _LimitCard({required this.paisa, required this.bangla, required this.onEdit, required this.onMinus, required this.onPlus});
  final int paisa;
  final bool bangla;
  final VoidCallback onEdit;
  final VoidCallback? onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final s = Section.settings;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 18, 18, 18),
      decoration: BoxDecoration(color: s.main, borderRadius: BorderRadius.circular(kRadiusCard + 8)),
      child: Row(children: [
        Expanded(
          child: Semantics(
            button: true,
            label: 'Change daily limit',
            child: GestureDetector(
              onTap: onEdit,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AppText('Daily limit', size: TextSizes.body, color: s.paleText),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AppText(formatTk(paisa, bangla: bangla), size: TextSizes.bigAmount, weight: FontWeight.w800, color: Colors.white),
                ),
              ]),
            ),
          ),
        ),
        Opacity(
          opacity: onMinus == null ? 0.4 : 1,
          child: RoundIconButton(icon: Icons.remove, label: 'Lower', background: s.lift, color: Colors.white, onPressed: onMinus ?? () {}),
        ),
        const SizedBox(width: 10),
        RoundIconButton(icon: Icons.add, label: 'Higher', background: kYellow, color: kInk, onPressed: onPlus),
      ]),
    );
  }
}

class _PictureTile extends StatelessWidget {
  const _PictureTile({required this.en, required this.bn, required this.picture, required this.onTap});
  final String en;
  final String bn;
  final Widget picture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bangla = context.bangla;
    return Material(
      color: c.raised,
      borderRadius: BorderRadius.circular(kRadiusCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(kRadiusCard),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AppText.name(bangla ? bn : en),
                if (!bangla) AppText.smallest(bn),
              ]),
            ),
            picture,
          ]),
        ),
      ),
    );
  }
}

/// The four section colours as a 2 by 2 square of dots.
class _FourDots extends StatelessWidget {
  const _FourDots(this.colors);
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    Widget dot(Color c) => Container(width: 18, height: 18, margin: const EdgeInsets.all(2), decoration: BoxDecoration(color: c, shape: BoxShape.circle));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [dot(colors[0]), dot(colors[1])]),
      Row(mainAxisSize: MainAxisSize.min, children: [dot(colors[2]), dot(colors[3])]),
    ]);
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(color: c.control, borderRadius: BorderRadius.circular(kRadiusControl)),
      child: Icon(icon, color: c.text),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.icon, required this.title, required this.text, required this.value, required this.onChanged});
  final IconData icon;
  final String title;
  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        _IconBox(icon),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppText.name(title),
            AppText.small(text),
          ]),
        ),
        Switch(value: value, onChanged: onChanged, activeTrackColor: Section.settings.main),
      ]),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.title, required this.onTap, this.pill});
  final IconData icon;
  final String title;
  final String? pill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          _IconBox(icon),
          const SizedBox(width: 14),
          Expanded(child: AppText.name(title)),
          if (pill != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: kMint, borderRadius: BorderRadius.circular(99)),
              child: AppText(pill!, size: TextSizes.small, weight: FontWeight.w700, color: kInk),
            ),
          Icon(Icons.chevron_right, color: c.subText),
        ]),
      ),
    );
  }
}

class _EmailRow extends ConsumerStatefulWidget {
  const _EmailRow({required this.onMessage});
  final void Function(String) onMessage;

  @override
  ConsumerState<_EmailRow> createState() => _EmailRowState();
}

class _EmailRowState extends ConsumerState<_EmailRow> {
  bool _syncing = false;

  String _statusText(bool emailOn, String? email) {
    if (!emailOn) return 'Card statements and receipts';
    if (email != null) return email;
    return 'Connected';
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsStateProvider);
    final ctl = ref.read(settingsStateProvider.notifier);
    final email = ref.watch(gmailEmailProvider).value;

    return Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          const _IconBox(Icons.mail_outline),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const AppText.name('Read bank email'),
              AppText.small(_syncing ? 'Reading emails…' : _statusText(s.emailOn, email)),
            ]),
          ),
          if (s.emailOn && !_syncing)
            IconButton(
              icon: const Icon(Icons.refresh, size: 20),
              tooltip: 'Sync now',
              onPressed: () => _sync(ref),
            ),
          Switch(
            value: s.emailOn,
            onChanged: (on) => _toggle(on, ref, ctl),
            activeTrackColor: Section.settings.main,
          ),
        ]),
      ),
    ]);
  }

  Future<void> _toggle(bool on, WidgetRef ref, dynamic ctl) async {
    final gmail = ref.read(gmailReaderProvider);
    if (!on) {
      await ctl.setEmailOn(false);
      await gmail.disconnect();
      ref.invalidate(gmailEmailProvider);
      return;
    }
    if (!gmail.configured) {
      widget.onMessage('Email reading needs a one-time setup first. See the README, part "Gmail".');
      return;
    }
    try {
      final email = await gmail.connect();
      if (email == null) {
        if (mounted) widget.onMessage('Google did not give permission. Nothing was read.');
        return;
      }
      await ctl.setEmailOn(true);
      ref.invalidate(gmailEmailProvider);
      await _sync(ref);
    } catch (e) {
      if (mounted) widget.onMessage('Could not connect to Google: $e');
    }
  }

  Future<void> _sync(WidgetRef ref) async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final r = await ref.read(gmailReaderProvider).sync(days: 30, interactive: true);
      if (mounted) widget.onMessage('Read your bank emails. ${r.added} new, ${r.duplicates} already seen.');
    } on GmailAuthException catch (e) {
      if (mounted) widget.onMessage('$e Sign in again by turning email off and on.');
    } catch (e) {
      if (mounted) widget.onMessage('Could not read emails: $e');
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }
}
