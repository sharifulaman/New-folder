import 'package:go_router/go_router.dart';

import '../features/add/add_entry_page.dart';
import '../features/add/scan_receipt_page.dart';
import '../features/ai/assistant_page.dart';
import '../features/accounts/accounts_page.dart';
import '../features/check/check_page.dart';
import '../features/entries/entries_page.dart';
import '../features/goals/goal_plan_page.dart';
import '../features/goals/goals_page.dart';
import '../features/goals/new_goal_page.dart';
import '../features/entries/entry_details_page.dart';
import '../features/pdf/pdf_page.dart';
import '../features/reports/reports_page.dart';
import '../features/settings/app_colours_page.dart';
import '../features/settings/category_colours_page.dart';
import '../features/settings/app_icon_page.dart';
import '../features/settings/app_update_page.dart';
import '../features/settings/manage_categories_page.dart';
import '../features/settings/backup_page.dart';
import '../features/settings/budget_page.dart';
import '../features/settings/settings_page.dart';
import '../features/start/allow_sms_page.dart';
import '../features/settings/passcode_page.dart';
import '../features/vault/add_card_page.dart';
import '../features/vault/vault_page.dart';
import '../features/voice/voice_page.dart';
import '../features/start/choose_accounts_page.dart';
import '../features/start/loading_page.dart';
import '../features/start/welcome_page.dart';
import '../features/today/today_page.dart';
import 'app_shell.dart';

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
          GoRoute(path: '/reports', builder: (_, __) => const ReportsPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/accounts', builder: (_, __) => const AccountsPage()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: '/goals', builder: (_, __) => const GoalsPage()),
        ]),
      ],
    ),
    GoRoute(
      path: '/add',
      builder: (_, s) => AddEntryPage(editId: int.tryParse(s.uri.queryParameters['edit'] ?? '')),
    ),
    GoRoute(
      path: '/scan',
      builder: (_, __) => const ScanReceiptPage(),
    ),
    GoRoute(path: '/voice', builder: (_, __) => const VoicePage()),
    GoRoute(path: '/goal/new', builder: (_, __) => const NewGoalPage()),
    GoRoute(path: '/goal/:id', builder: (_, s) => GoalPlanPage(goalId: int.parse(s.pathParameters['id']!))),
    GoRoute(path: '/entries', builder: (_, __) => const EntriesPage()),
    GoRoute(path: '/entry/:id', builder: (_, s) => EntryDetailsPage(id: int.parse(s.pathParameters['id']!))),
    GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
    GoRoute(path: '/settings/colours', builder: (_, __) => const AppColoursPage()),
    GoRoute(path: '/settings/chart-colours', builder: (_, __) => const CategoryColoursPage()),
    GoRoute(path: '/settings/icon', builder: (_, __) => const AppIconPage()),
    GoRoute(path: '/settings/categories', builder: (_, __) => const ManageCategoriesPage()),
    GoRoute(path: '/settings/backup', builder: (_, __) => const BackupPage()),
    GoRoute(path: '/assistant', builder: (_, __) => const AssistantPage()),
    GoRoute(path: '/settings/budgets', builder: (_, __) => const BudgetPage()),
    GoRoute(path: '/settings/passcode', builder: (_, __) => const PasscodePage()),
    GoRoute(
      path: '/settings/update',
      builder: (_, s) => AppUpdatePage(startNow: s.uri.queryParameters['install'] == '1'),
    ),
    GoRoute(path: '/check', builder: (_, __) => const CheckPage()),
    GoRoute(path: '/pdf', builder: (_, __) => const PdfPage()),
    GoRoute(path: '/vault', builder: (_, __) => const VaultPage()),
    GoRoute(path: '/vault/add', builder: (_, __) => const AddCardPage()),
  ],
);
