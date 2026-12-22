import 'package:shared_preferences/shared_preferences.dart';

enum Look { auto, light, dark, black }

/// Small settings in shared_preferences. Amounts in paisa.
class AppSettings {
  AppSettings(this._p);
  final SharedPreferences _p;

  int get dailyLimit => _p.getInt('dailyLimit') ?? 150000; // Tk 1,500
  String get language => _p.getString('language') ?? 'en';
  Look get look => Look.values.byName(_p.getString('look') ?? 'auto');
  bool get onboarded => _p.getBool('onboarded') ?? false;
  int? get lastAccountId => _p.getInt('lastAccountId');
  String get userName => _p.getString('userName') ?? '';

  bool get smsOn => _p.getBool('smsOn') ?? false;
  int get lastSmsReadAt => _p.getInt('lastSmsReadAt') ?? 0;

  /// How much less per day the user chose to spend for a goal (paisa). 0 = no change.
  int goalLess(int goalId) => _p.getInt('goalLess_$goalId') ?? 0;

  /// The one-time "Bangla voice may need internet" note.
  bool get voiceNoticeSeen => _p.getBool('voiceNoticeSeen') ?? false;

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
  Future<void> setUserName(String v) => _p.setString('userName', v);
}
