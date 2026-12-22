import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database.dart';

/// Locked backup (section 6, Settings). Pure Dart: no Flutter widgets.
///
/// What is inside: accounts, entries, remembered answers, goals, deposits, seen-SMS marks and settings.
/// Not inside: card numbers (they never leave Android Keystore) and the database key.
/// The file is locked with your password: PBKDF2-SHA256 makes a key, AES-256-GCM locks the data.
/// Takzo never keeps the password. If it is forgotten, the backup cannot be opened by anyone.

const backupFormat = 1;
const defaultIterations = 150000;

class WrongPasswordException implements Exception {
  const WrongPasswordException();
  @override
  String toString() => 'Wrong password, or not a Takzo backup.';
}

/// Settings that travel with a backup. Nothing secret.
const _settingKeys = ['dailyLimit', 'language', 'look', 'userName', 'themeColours', 'themePreset', 'nightlySummary'];

/// Everything to back up, as plain JSON.
Future<Map<String, dynamic>> exportAll(AppDatabase db, SharedPreferences prefs) async {
  List<Map<String, dynamic>> rows(List<dynamic> list) => [for (final r in list) (r.toJson() as Map<String, dynamic>)];
  final settings = <String, Object?>{
    for (final k in prefs.getKeys())
      if (_settingKeys.contains(k) || k.startsWith('goalLess_')) k: prefs.get(k),
  };
  return {
    'app': 'takzo',
    'format': backupFormat,
    'schema': db.schemaVersion,
    'madeAt': DateTime.now().toUtc().toIso8601String(),
    'accounts': rows(await db.select(db.accounts).get()),
    'entries': rows(await db.select(db.entries).get()),
    'rules': rows(await db.select(db.merchantRules).get()),
    'goals': rows(await db.select(db.goals).get()),
    'deposits': rows(await db.select(db.goalDeposits).get()),
    'smsSeen': rows(await db.select(db.smsSeen).get()),
    'settings': settings,
  };
}

/// Replaces everything on this phone with the backup. Cards already on this phone stay.
Future<void> importAll(AppDatabase db, SharedPreferences prefs, Map<String, dynamic> data) async {
  if (data['app'] != 'takzo') throw const FormatException('Not a Takzo backup');
  List<Map<String, dynamic>> list(String k) => (data[k] as List? ?? const []).cast<Map<String, dynamic>>();
  await db.transaction(() async {
    await db.delete(db.goalDeposits).go();
    await db.delete(db.entries).go();
    await db.delete(db.merchantRules).go();
    await db.delete(db.goals).go();
    await db.delete(db.accounts).go();
    await db.delete(db.smsSeen).go();
    await db.batch((b) {
      b.insertAll(db.accounts, [for (final m in list('accounts')) Account.fromJson(m)]);
      b.insertAll(db.goals, [for (final m in list('goals')) Goal.fromJson(m)]);
      b.insertAll(db.entries, [for (final m in list('entries')) Entry.fromJson(m)]);
      b.insertAll(db.merchantRules, [for (final m in list('rules')) MerchantRule.fromJson(m)]);
      b.insertAll(db.goalDeposits, [for (final m in list('deposits')) GoalDeposit.fromJson(m)]);
      b.insertAll(db.smsSeen, [for (final m in list('smsSeen')) SmsSeenData.fromJson(m)]);
    });
  });
  final settings = (data['settings'] as Map?)?.cast<String, Object?>() ?? const {};
  for (final e in settings.entries) {
    final v = e.value;
    if (v is int) await prefs.setInt(e.key, v);
    if (v is bool) await prefs.setBool(e.key, v);
    if (v is String) await prefs.setString(e.key, v);
    if (v is double) await prefs.setDouble(e.key, v);
  }
}

final _aes = AesGcm.with256bits();

Future<SecretKey> _key(String password, List<int> salt, int iterations) =>
    Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256)
        .deriveKeyFromPassword(password: password, nonce: salt);

/// Locks [data] with [password]. Returns the file bytes.
Future<Uint8List> lockBackup(Map<String, dynamic> data, String password, {int iterations = defaultIterations}) async {
  final salt = SecretKeyData.random(length: 16).bytes;
  final key = await _key(password, salt, iterations);
  final plain = gzip.encode(utf8.encode(jsonEncode(data)));
  final box = await _aes.encrypt(plain, secretKey: key);
  final file = {
    'takzo_backup': backupFormat,
    'kdf': 'pbkdf2-sha256',
    'iterations': iterations,
    'salt': base64Encode(salt),
    'nonce': base64Encode(box.nonce),
    'mac': base64Encode(box.mac.bytes),
    'data': base64Encode(box.cipherText),
  };
  return Uint8List.fromList(utf8.encode(jsonEncode(file)));
}

/// Opens a locked backup. Throws [WrongPasswordException] for a wrong password or a damaged file.
Future<Map<String, dynamic>> unlockBackup(List<int> bytes, String password) async {
  try {
    final f = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (f['takzo_backup'] == null) throw const WrongPasswordException();
    final key = await _key(password, base64Decode(f['salt'] as String), f['iterations'] as int);
    final box = SecretBox(base64Decode(f['data'] as String),
        nonce: base64Decode(f['nonce'] as String), mac: Mac(base64Decode(f['mac'] as String)));
    final plain = await _aes.decrypt(box, secretKey: key);
    return jsonDecode(utf8.decode(gzip.decode(plain))) as Map<String, dynamic>;
  } on SecretBoxAuthenticationError {
    throw const WrongPasswordException();
  } on FormatException {
    throw const WrongPasswordException();
  }
}
