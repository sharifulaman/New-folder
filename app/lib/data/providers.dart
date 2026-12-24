import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/tokens.dart';
import '../core/dates.dart';
import '../core/theme_mix.dart';
import '../core/money_rules.dart';
import 'account_repository.dart';
import 'category_repository.dart';
import '../vault/card_secrets.dart';
import 'banks.dart';
import 'card_repository.dart';
import 'database.dart';
import 'entry_repository.dart';
import 'goal_repository.dart';
import '../core/month_summary.dart';
import 'rule_repository.dart';
import 'settings.dart';
import '../sms/sms_platform.dart';
import '../sms/sms_sync.dart';

/// Overridden in main() with the real objects.
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());
final settingsProvider = Provider<AppSettings>((ref) => throw UnimplementedError());

final banksProvider = FutureProvider<List<Bank>>((ref) => loadBanks());

final entryRepositoryProvider = Provider((ref) => EntryRepository(ref.watch(databaseProvider)));
final accountRepositoryProvider = Provider((ref) => AccountRepository(ref.watch(databaseProvider)));
final categoryRepositoryProvider = Provider((ref) => CategoryRepository(ref.watch(databaseProvider)));
final allCategoriesProvider = StreamProvider((ref) => ref.watch(categoryRepositoryProvider).watchAllCategories());

/// Settings that screens react to. Changing one rebuilds the screens that watch it.
class SettingsState {
  const SettingsState({
    required this.dailyLimit,
    required this.language,
    required this.look,
    required this.onboarded,
    required this.smsOn,
    this.themeColours = '',
    this.appIcon = 'tiger_purple',
    this.nightlySummary = false,
    this.emailOn = false,
  });
  final int dailyLimit;
  final String language;
  final Look look;
  final bool onboarded;
  final bool smsOn;
  final String themeColours;
  final String appIcon;
  final bool nightlySummary;
  final bool emailOn;
  bool get bangla => language == 'bn';
}

class SettingsController extends Notifier<SettingsState> {
  AppSettings get _s => ref.read(settingsProvider);

  @override
  SettingsState build() {
    final s = ref.watch(settingsProvider);
    return _from(s);
  }

  SettingsState _from(AppSettings s) {
    SectionPalette.apply(parseThemeColours(s.themeColours));
    return SettingsState(
      dailyLimit: s.dailyLimit,
      language: s.language,
      look: s.look,
      onboarded: s.onboarded,
      smsOn: s.smsOn,
      themeColours: s.themeColours,
      appIcon: s.appIcon,
      nightlySummary: s.nightlySummary,
      emailOn: s.emailOn,
    );
  }

  SettingsState _read() => _from(_s);

  Future<void> setDailyLimit(int v) async { await _s.setDailyLimit(v); state = _read(); }
  Future<void> setLanguage(String v) async { await _s.setLanguage(v); state = _read(); }
  Future<void> setLook(Look v) async { await _s.setLook(v); state = _read(); }
  Future<void> setSmsOn(bool v) async { await _s.setSmsOn(v); state = _read(); }
  /// [colours] null = the design colours.
  Future<void> setTheme(List<HueDark>? colours, int preset) async {
    await _s.setTheme(colours == null ? '' : themeColoursText(colours), preset);
    state = _read();
  }

  Future<void> setAppIcon(String v) async { await _s.setAppIcon(v); state = _read(); }
  Future<void> setNightlySummary(bool v) async { await _s.setNightlySummary(v); state = _read(); }
  Future<void> setEmailOn(bool v) async { await _s.setEmailOn(v); state = _read(); }
  Future<void> finishOnboarding() async { await _s.setOnboarded(true); state = _read(); }
}

final settingsStateProvider = NotifierProvider<SettingsController, SettingsState>(SettingsController.new);

/// Ticks every minute so "today" rolls over at midnight in Dhaka.
final clockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now());
});

/// The current time. Tests override this to pin a date.
final nowProvider = Provider<DateTime>((ref) => ref.watch(clockProvider).value ?? DateTime.now());

final todayStartProvider = Provider<DateTime>((ref) => dayStart(ref.watch(nowProvider)));

final todayEntriesProvider = StreamProvider<List<Entry>>((ref) {
  final start = ref.watch(todayStartProvider);
  return ref.watch(entryRepositoryProvider)
      .watchBetween(start, start.add(const Duration(days: 1)));
});

final allEntriesProvider = StreamProvider<List<Entry>>(
    (ref) => ref.watch(entryRepositoryProvider).watchAll());

final needsCheckProvider = StreamProvider<List<Entry>>(
    (ref) => ref.watch(entryRepositoryProvider).watchNeedsCheck());

final checkCountProvider = Provider<AsyncValue<int>>(
    (ref) => ref.watch(needsCheckProvider).whenData((l) => l.length));

final ruleRepositoryProvider = Provider((ref) => RuleRepository(ref.watch(databaseProvider)));

final accountsProvider = StreamProvider<List<Account>>(
    (ref) => ref.watch(accountRepositoryProvider).watchActive());

/// Today's numbers, ready for the Today screen.
class TodaySummary {
  const TodaySummary({required this.spent, required this.limit, required this.left, required this.status});
  final int spent;
  final int limit;
  final int left;
  final LimitStatus status;
}

final todaySummaryProvider = Provider<TodaySummary>((ref) {
  final limit = ref.watch(settingsStateProvider).dailyLimit;
  final spent = spentOf(ref.watch(todayEntriesProvider).value ?? const []);
  return TodaySummary(
    spent: spent,
    limit: limit,
    left: leftToday(dailyLimit: limit, spentToday: spent),
    status: limitStatus(dailyLimit: limit, spentToday: spent),
  );
});

/// Name to show for an account: bank name, or "Cash". Needs banks.json loaded.
final accountNameProvider = Provider<String Function(int accountId)>((ref) {
  final banks = {for (final b in ref.watch(banksProvider).value ?? const <Bank>[]) b.id: b};
  final accounts = {for (final a in ref.watch(accountsProvider).value ?? const <Account>[]) a.id: a};
  return (id) {
    final a = accounts[id];
    if (a == null) return '';
    if (a.kind == AccountKind.cash) return 'Cash';
    if (a.bankId == 'unknown') return 'Unknown bank';
    final name = banks[a.bankId]?.name ?? a.bankId;
    return a.last4 == null ? name : '$name ··${a.last4}';
  };
});

final smsPlatformProvider = Provider((ref) => SmsPlatform());

final smsSyncProvider = Provider((ref) => SmsSync(
      ref.watch(databaseProvider),
      ref.watch(smsPlatformProvider),
      ref.watch(settingsProvider),
      () => ref.read(banksProvider.future),
    ));

final goalRepositoryProvider = Provider((ref) => GoalRepository(ref.watch(databaseProvider)));

final goalsProvider = StreamProvider<List<Goal>>((ref) => ref.watch(goalRepositoryProvider).watchAll());

/// "December so far", from all entries. Updates by itself when an entry is saved.
final monthSummaryProvider = Provider<MonthSummary>((ref) {
  return monthSummary(ref.watch(allEntriesProvider).value ?? const [], ref.watch(nowProvider));
});

final cardRepositoryProvider =
    Provider((ref) => CardRepository(ref.watch(databaseProvider), ref.watch(cardSecretsProvider)));
final cardsProvider = StreamProvider<List<Card>>((ref) => ref.watch(cardRepositoryProvider).watchAll());
