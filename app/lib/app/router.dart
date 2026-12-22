import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/add/add_entry_page.dart';
import '../features/check/check_page.dart';
import '../features/entries/entries_page.dart';
import '../features/entries/entry_details_page.dart';
import '../features/settings/settings_page.dart';
import '../features/start/allow_sms_page.dart';
import '../features/start/choose_accounts_page.dart';
import '../features/start/loading_page.dart';
import '../features/start/welcome_page.dart';
import '../features/today/today_page.dart';
import '../widgets/widgets.dart';
import 'app_shell.dart';
import 'tokens.dart';

/// Every screen and its address, in one place.
final router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, __) => const LoadingPage()),
    GoRoute(path: '/welcome', builder: (_, __) => const WelcomePage()),
    GoRoute(
      path: '/choose-accounts',
      builder: (_, s) => ChooseAccountsPage(onboarding: s.uri.queryParameters['onboarding'] == '1'),
    ),
    GoRoute(
      path: '/allow-sms',
      builder: (_, s) => AllowSmsPage(onboarding: s.uri.queryParameters['onboarding'] == '1'),
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, __, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/today', builder: (_, __) => const TodayPage())]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/reports', builder: (_, __) => const ComingSoon(section: Section.reports, title: 'Reports', phase: 3)),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/accounts', builder: (_, __) => const ComingSoon(section: Section.accounts, title: 'Accounts', phase: 3)),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/goals', builder: (_, __) => const ComingSoon(section: Section.goals, title: 'Goals', phase: 3)),
        ]),
      ],
    ),
    GoRoute(
      path: '/add',
      builder: (_, s) => AddEntryPage(editId: int.tryParse(s.uri.queryParameters['edit'] ?? '')),
    ),
    GoRoute(path: '/entries', builder: (_, __) => const EntriesPage()),
    GoRoute(path: '/entry/:id', builder: (_, s) => EntryDetailsPage(id: int.parse(s.pathParameters['id']!))),
    GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
    GoRoute(path: '/check', builder: (_, __) => const CheckPage()),
    GoRoute(path: '/vault', builder: (_, __) => const _LaterPage('Card vault', 4)),
  ],
);

class _LaterPage extends StatelessWidget {
  const _LaterPage(this.title, this.phase);
  final String title;
  final int phase;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            BackTitleBar(title: title),
            Expanded(child: EmptyState(title: 'Coming in phase $phase')),
          ]),
        ),
      );
}
