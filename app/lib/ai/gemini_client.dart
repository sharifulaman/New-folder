import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/categories.dart';
import '../core/money.dart';
import '../data/database.dart';

/// Optional spending assistant. Off until the user pastes their own Gemini key.
/// The key lives in Android Keystore. Only summed totals are sent, never raw SMS, titles,
/// card numbers or account numbers.

const _keyName = 'geminiKey';
const _storage = FlutterSecureStorage();
const defaultGeminiModel = 'gemini-3.8-flash';

/// Key built in by CI from the GEMINI_API_KEY secret. Empty in local builds.
const builtInGeminiKey = String.fromEnvironment('GEMINI_API_KEY');

/// The user's own key if they pasted one, otherwise the built-in key.
Future<String?> readGeminiKey() async {
  final own = await _storage.read(key: _keyName);
  if (own != null && own.isNotEmpty) return own;
  return builtInGeminiKey.isEmpty ? null : builtInGeminiKey;
}
Future<void> saveGeminiKey(String k) => _storage.write(key: _keyName, value: k.trim());
Future<void> clearGeminiKey() => _storage.delete(key: _keyName);

Future<String> geminiModel() async =>
    (await SharedPreferences.getInstance()).getString('geminiModel') ?? defaultGeminiModel;
Future<void> setGeminiModel(String m) async =>
    (await SharedPreferences.getInstance()).setString('geminiModel', m.trim().isEmpty ? defaultGeminiModel : m.trim());

class GeminiException implements Exception {
  const GeminiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// This month's totals per category plus budgets. No titles, no accounts.
String spendingSummary(List<Entry> all, int Function(String key) budget, DateTime now) {
  final start = DateTime(now.year, now.month);
  final byCat = <String, int>{};
  var total = 0;
  for (final e in all) {
    if (e.kind != EntryKind.expense || e.happenedAt.isBefore(start)) continue;
    final k = Category.fromId(e.category).en;
    byCat[k] = (byCat[k] ?? 0) + e.amount + e.fee;
    total += e.amount + e.fee;
  }
  final b = StringBuffer('Month ${now.year}-${now.month}, day ${now.day}. Total spent: ${formatTk(total)}.\n');
  for (final c in Category.values) {
    final spent = byCat[c.en] ?? 0;
    final limit = budget(c.name);
    if (spent == 0 && limit == 0) continue;
    b.writeln('- ${c.en}: ${formatTk(spent)}${limit > 0 ? ' of budget ${formatTk(limit)}' : ''}');
  }
  return b.toString();
}

Future<String> askGemini({required String question, required String summary, http.Client? client}) async {
  final key = await readGeminiKey();
  if (key == null || key.isEmpty) throw const GeminiException('Add your Gemini key in Settings first.');
  final model = await geminiModel();
  final c = client ?? http.Client();
  try {
    final res = await c
        .post(
          Uri.https('generativelanguage.googleapis.com', '/v1beta/models/$model:generateContent'),
          headers: {'Content-Type': 'application/json', 'x-goog-api-key': key},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {
                  'text': 'You are a short, friendly helper inside a personal expense app in Bangladesh. '
                      'Answer in the same language as the user (Bangla or English). Amounts are in taka. '
                      'Use only the summary given. If it is not enough, say so.'
                }
              ]
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': 'Spending summary:\n$summary\nQuestion: $question'}
                ]
              }
            ],
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode == 400 || res.statusCode == 403) {
      throw const GeminiException('Gemini did not accept the key or model name. Check them in Settings.');
    }
    if (res.statusCode == 429) throw const GeminiException('Too many questions. Try again in a minute.');
    if (res.statusCode != 200) throw GeminiException('Gemini error ${res.statusCode}.');
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final text = ((j['candidates'] as List?)?.firstOrNull?['content']?['parts'] as List?)?.firstOrNull?['text'];
    if (text is! String || text.isEmpty) throw const GeminiException('No answer came back.');
    return text.trim();
  } on GeminiException {
    rethrow;
  } catch (_) {
    throw const GeminiException('Could not reach Gemini. Check your internet.');
  } finally {
    if (client == null) c.close();
  }
}
