import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/tokens.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';
import '../../widgets/widgets.dart';

/// 20 Settings. Phase 1: daily limit, language, look, banks and wallets.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsStateProvider);
    final ctl = ref.read(settingsStateProvider.notifier);
    return SectionPage(
      section: Section.settings,
      title: 'Settings',
      subtitle: 'সেটিংস',
      leading: RoundIconButton(icon: Icons.chevron_left, label: 'Back', onPressed: () => context.pop()),
      child: ListView(padding: const EdgeInsets.only(top: 8, bottom: 24), children: [
        SettingRow(
          icon: Icons.speed,
          label: 'Daily limit',
          value: formatTk(s.dailyLimit, bangla: s.bangla),
          onTap: () async {
            final v = await askAmount(context, title: 'Daily limit', initial: s.dailyLimit);
            if (v != null) await ctl.setDailyLimit(v);
          },
        ),
        const SectionTitle('Language · ভাষা'),
        SegmentedTabs(
          labels: const ['English', 'বাংলা'],
          index: s.bangla ? 1 : 0,
          onChanged: (i) => ctl.setLanguage(i == 1 ? 'bn' : 'en'),
        ),
        const SectionTitle('Look'),
        SegmentedTabs(
          labels: const ['Auto', 'Light', 'Dark', 'Black'],
          index: Look.values.indexOf(s.look),
          onChanged: (i) => ctl.setLook(Look.values[i]),
        ),
        const SizedBox(height: 12),
        SettingRow(
          icon: Icons.sms_outlined,
          label: 'Read bank SMS',
          child: Switch(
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
        ),
        SettingRow(
          icon: Icons.account_balance_outlined,
          label: 'Banks and wallets',
          onTap: () => context.push('/choose-accounts'),
        ),
      ]),
    );
  }
}
