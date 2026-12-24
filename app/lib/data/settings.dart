import 'package:shared_preferences/shared_preferences.dart';

enum Look { auto, light, dark, black }

/// Small settings in shared_preferences. Amounts in paisa.
class AppSettings {
  AppSettings(this._p);
  final SharedPreferences _p;

  int get dailyLimit => _p.getInt('dailyLimit') ?? 0;
  String get language => _p.getString('language') ?? 'en';
  Look get look => Look.values.byName(_p.getString('look') ?? 'auto');
  bool get onboarded => _p.getBool('onboarded') ?? false;
  int? get lastAccountId => _p.getInt('lastAccountId');
  String get userName => _p.getString('userName') ?? '';

  bool get smsOn => _p.getBool('smsOn') ?? false;
  int get lastSmsReadAt => _p.getInt('lastSmsReadAt') ?? 0;

  /// How much less per day the user chose to spend for a goal (paisa). 0 = no change.
  int goalLess(int goalId) => _p.getInt('goalLess_$goalId') ?? 0;

  /// Monthly budget for a category, in paisa. 0 = no budget.
  int categoryBudget(String categoryKey) => _p.getInt('budget_$categoryKey') ?? 0;
  Future<void> setCategoryBudget(String categoryKey, int paisa) => _p.setInt('budget_$categoryKey', paisa);

  /// The one-time "Bangla voice may need internet" note.
  bool get voiceNoticeSeen => _p.getBool('voiceNoticeSeen') ?? false;

  /// Own section colours, "h,k;h,k;h,k;h,k". Empty = design colours.
  String get themeColours => _p.getString('themeColours') ?? '';

  /// Which ready theme is chosen (0-4), or -1 for your own colours.
  int get themePreset => _p.getInt('themePreset') ?? 0;

  /// App icon: "tiger_purple" style id.
  String get appIcon => _p.getString('appIcon') ?? 'tiger_purple';

  bool get nightlySummary => _p.getBool('nightlySummary') ?? false;
  bool get emailOn => _p.getBool('emailOn') ?? false;
  bool get driveBackupOn => _p.getBool('driveBackupOn') ?? false;
  String get driveBackupPassword => _p.getString('driveBackupPassword') ?? '';
  bool get autoUpdate => _p.getBool('autoUpdate') ?? true;
  bool get tellUpdate => _p.getBool('tellUpdate') ?? true;

  /// First start shows the long loading animation, after that 1 second.
  bool get seenIntro => _p.getBool('seenIntro') ?? false;

  bool get bangla => language == 'bn';

  Future<void> setDailyLimit(int v) => _p.setInt('dailyLimit', v);
  Future<void> setLanguage(String v) => _p.setString('language', v);
  Future<void> setLook(Look v) => _p.setString('look', v.name);
  Future<void> setOnboarded(bool v) => _p.setBool('onboarded', v);
  Future<void> setLastAccountId(int v) => _p.setInt('lastAccountId', v);
  Future<void> setGoalLess(int goalId, int v) => _p.setInt('goalLess_$goalId', v);
  Future<void> setSmsOn(bool v) => _p.setBool('smsOn', v);
  Future<void> setLastSmsReadAt(int v) => _p.setInt('lastSmsReadAt', v);
  Future<void> setVoiceNoticeSeen(bool v) => _p.setBool('voiceNoticeSeen', v);
  Future<void> setTheme(String colours, int preset) async {
    await _p.setString('themeColours', colours);
    await _p.setInt('themePreset', preset);
  }

  /// Custom category colours, "AARRGGBB,AARRGGBB,..." for the 8 categories. Empty = design colours.
  String get categoryColours => _p.getString('categoryColours') ?? '';
  Future<void> setCategoryColours(String v) => _p.setString('categoryColours', v);

  Future<void> setAppIcon(String v) => _p.setString('appIcon', v);
  Future<void> setNightlySummary(bool v) => _p.setBool('nightlySummary', v);
  Future<void> setEmailOn(bool v) => _p.setBool('emailOn', v);
  Future<void> setDriveBackupOn(bool v) => _p.setBool('driveBackupOn', v);
  Future<void> setDriveBackupPassword(String v) => _p.setString('driveBackupPassword', v);
  Future<void> setAutoUpdate(bool v) => _p.setBool('autoUpdate', v);
  Future<void> setTellUpdate(bool v) => _p.setBool('tellUpdate', v);
  Future<void> setSeenIntro(bool v) => _p.setBool('seenIntro', v);
  Future<void> setUserName(String v) => _p.setString('userName', v);
}
