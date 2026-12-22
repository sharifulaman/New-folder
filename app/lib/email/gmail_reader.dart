import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/gmail/v1.dart' as gmail;
import 'package:http/http.dart' as http;

import '../data/banks.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../sms/sms_gate.dart';
import '../sms/sms_parser.dart' show banksIn;
import '../sms/sms_processor.dart';
import 'email_config.dart';

/// Reads bank emails with the Gmail API, read-only, on the phone. Only bank senders are searched.
/// Each email goes through the same steps as an SMS (bank? OTP? seen? same payment twice?).
/// Nothing is sent anywhere; Takzo only reads.

/// The Gmail search: bank senders only, last [days] days.
String bankEmailQuery(int days) => 'from:(${kBankEmailDomains.map((d) => '@$d').join(' OR ')}) newer_than:${days}d';

/// Plain text of an email: the text part, or the HTML part with tags removed.
String emailText(gmail.MessagePart? part) {
  if (part == null) return '';
  String decode(String? data) => data == null ? '' : utf8.decode(base64Url.decode(base64Url.normalize(data)), allowMalformed: true);
  if (part.mimeType == 'text/plain') return decode(part.body?.data);
  final kids = part.parts ?? const <gmail.MessagePart>[];
  for (final k in kids) {
    if (k.mimeType == 'text/plain') return decode(k.body?.data);
  }
  for (final k in kids) {
    final t = emailText(k);
    if (t.isNotEmpty) return t;
  }
  if (part.mimeType == 'text/html') {
    return decode(part.body?.data)
        .replaceAll(RegExp(r'<(style|script)[^>]*>.*?</\1>', dotAll: true, caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
  return '';
}

class _AuthClient extends http.BaseClient {
  _AuthClient(this._headers);
  final Map<String, String> _headers;
  final _inner = http.Client();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest r) => _inner.send(r..headers.addAll(_headers));
  @override
  void close() => _inner.close();
}

enum EmailState { needsSetup, signedOut, ready }

class GmailReader {
  GmailReader(this._db);
  final AppDatabase _db;
  static const _scope = gmail.GmailApi.gmailReadonlyScope;
  static bool _initialised = false;

  bool get configured => kGoogleWebClientId.isNotEmpty;

  Future<void> _init() async {
    if (_initialised) return;
    await GoogleSignIn.instance.initialize(serverClientId: kGoogleWebClientId);
    _initialised = true;
  }

  /// Signs in (shows Google's screen when [interactive]) and returns the headers to call Gmail.
  Future<Map<String, String>?> _headers({required bool interactive}) async {
    if (!configured) return null;
    await _init();
    GoogleSignInAccount? user = await GoogleSignIn.instance.attemptLightweightAuthentication();
    if (user == null && interactive) user = await GoogleSignIn.instance.authenticate(scopeHint: const [_scope]);
    if (user == null) return null;
    return user.authorizationClient.authorizationHeaders(const [_scope], promptIfNecessary: interactive);
  }

  /// Turn on: asks Google for read-only access. False when the user said no.
  Future<bool> connect() async => (await _headers(interactive: true)) != null;

  Future<void> disconnect() async {
    if (!configured) return;
    await _init();
    await GoogleSignIn.instance.disconnect();
  }

  /// Reads bank emails of the last [days] days. Returns how many became entries.
  Future<SmsBatchResult> sync({int days = 30, bool interactive = false}) async {
    final headers = await _headers(interactive: interactive);
    if (headers == null) return SmsBatchResult();
    final client = _AuthClient(headers);
    try {
      final api = gmail.GmailApi(client);
      final banks = await loadBanks();
      final items = <RawSms>[];
      String? page;
      do {
        final list = await api.users.messages.list('me', q: bankEmailQuery(days), maxResults: 100, pageToken: page);
        for (final ref in list.messages ?? const <gmail.Message>[]) {
          final m = await api.users.messages.get('me', ref.id!, format: 'full');
          final from = m.payload?.headers?.firstWhere((h) => h.name?.toLowerCase() == 'from', orElse: () => gmail.MessagePartHeader()).value ?? '';
          final bank = _bankFor(from, banks);
          if (bank == null) continue;
          final text = emailText(m.payload);
          if (text.isEmpty) continue;
          items.add(RawSms(
            sender: bank,
            body: text.length > 4000 ? text.substring(0, 4000) : text,
            at: DateTime.fromMillisecondsSinceEpoch(int.tryParse(m.internalDate ?? '') ?? 0),
            source: EntrySource.email,
          ));
        }
        page = list.nextPageToken;
      } while (page != null && items.length < 500);
      return await SmsProcessor(_db, banks).processAll(items);
    } finally {
      client.close();
    }
  }

  /// The bank name for an email sender, using the bank's own SMS words ("BRAC Bank <alerts@bracbank.com>").
  String? _bankFor(String from, List<Bank> banks) {
    final lower = from.toLowerCase();
    if (!kBankEmailDomains.any((d) => lower.contains('@$d') || lower.contains('.$d'))) return null;
    final names = banksIn(from.replaceAll(RegExp(r'[@.]'), ' '));
    if (names.isNotEmpty) return names.first;
    final byHint = matchBank(from, banks);
    return byHint?.name ?? from;
  }
}

final gmailReaderProvider = Provider((ref) => GmailReader(ref.watch(databaseProvider)));
