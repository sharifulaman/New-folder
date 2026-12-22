import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../core/categories.dart';
import '../core/dates.dart';
import '../core/masking.dart';
import '../data/banks.dart';
import '../data/database.dart';
import 'sms_gate.dart';
import 'sms_parser.dart';

/// One SMS as it comes from Android.
class RawSms {
  const RawSms({required this.sender, required this.body, required this.at, this.id, this.source = EntrySource.sms});
  final String sender;
  final String body;
  final DateTime at;

  /// sms, or email for bank emails (Gmail). Email that cannot be read is skipped, not kept.
  final EntrySource source;

  /// Queue id from Kotlin, so it can be removed after it is handled.
  final String? id;
}

class SmsBatchResult {
  int added = 0;
  int merged = 0;
  int duplicates = 0;
  int ignored = 0;
  int toCheck = 0;

  void add(SmsBatchResult o) {
    added += o.added;
    merged += o.merged;
    duplicates += o.duplicates;
    ignored += o.ignored;
    toCheck += o.toCheck;
  }
}

/// SMS arrives -> is it a bank? -> drop OTP -> read it -> same payment twice? -> save.
/// The only place that turns a message into an entry. Used by the app and by the background worker.
class SmsProcessor {
  SmsProcessor(this._db, this._banks);
  final AppDatabase _db;
  final List<Bank> _banks;

  Future<SmsBatchResult> processAll(Iterable<RawSms> messages) async {
    final sorted = messages.toList()..sort((a, b) => a.at.compareTo(b.at));
    final result = SmsBatchResult();
    for (final m in sorted) {
      await _db.transaction(() => _one(m, result));
    }
    return result;
  }

  Future<void> _one(RawSms m, SmsBatchResult out) async {
    // Rule 3: not a bank or wallet -> skipped, never stored.
    if (!isBankMessage(m.sender, m.body, _banks)) {
      out.ignored++;
      return;
    }
    final res = parseSms(m.body, toDhaka(m.at), m.sender);
    // Rule 2: OTP is dropped at once. Nothing saved, not even a hash.
    if (res.skip == SmsSkip.otp) {
      out.ignored++;
      return;
    }
    final hash = sha256.convert(utf8.encode('${m.sender}|${m.at.millisecondsSinceEpoch}|${m.body}')).toString();
    if (await (_db.select(_db.smsSeen)..where((s) => s.hash.equals(hash))).getSingleOrNull() != null) {
      out.duplicates++;
      return;
    }
    await _db.into(_db.smsSeen).insert(SmsSeenCompanion.insert(hash: hash, handledAt: DateTime.now()));

    final rec = res.record;
    if (rec == null) {
      if (m.source == EntrySource.email) {
        // Emails are often news or offers, not payments: only clear payment emails become entries.
        out.ignored++;
        return;
      }
      await _saveUnreadable(m, res.skip!);
      out.added++;
      out.toCheck++;
      return;
    }

    rec.note = maskNumbers(rec.note);
    rec.to = maskNumbers(rec.to);
    final dd = rec.d.split('-'), tt = rec.t.split(':');
    final happened = fromDhaka(DateTime.utc(
        int.parse(dd[0]), int.parse(dd[1]), int.parse(dd[2]), int.parse(tt[0]), int.parse(tt[1])));

    // Same payment twice?
    final pairs = await _recentSms(happened);
    final twin = findTwin(rec, [for (final p in pairs) p.$2]);
    if (twin != null) {
      final old = pairs.firstWhere((p) => identical(p.$2, twin)).$1;
      if (old.kind != EntryKind.transfer && rec.kind == 'transfer') {
        // The wallet message knows more than the bank's "Debited". Keep one entry, the better one.
        final from = await _account(rec.acct);
        final to = rec.to.isEmpty ? null : await _account(rec.to);
        await _db.update(_db.entries).replace(old.copyWith(
          kind: EntryKind.transfer,
          accountId: from.id,
          toAccountId: Value(to?.id),
          title: rec.note,
          category: 'other',
          needsCheck: rec.chk,
          trxId: Value(rec.trx.isEmpty ? old.trxId : rec.trx),
        ));
        out.merged++;
      } else {
        out.duplicates++;
      }
      return;
    }

    // Remembered answers beat guessing.
    final key = ruleKey(rec.note);
    final rule = await (_db.select(_db.merchantRules)..where((r) => r.matchText.equals(key))).getSingleOrNull();
    if (rule != null) {
      if (rec.chk) {
        rec.kind = rule.kind.name;
        rec.chk = false;
      }
      if (rec.kind == 'expense' || rec.kind == 'income') rec.cat = rule.category;
      await (_db.update(_db.merchantRules)..where((r) => r.id.equals(rule.id)))
          .write(MerchantRulesCompanion(timesUsed: Value(rule.timesUsed + 1)));
    }

    final from = await _account(rec.acct);
    final toId = rec.kind == 'transfer' && rec.to.isNotEmpty ? (await _account(rec.to)).id : null;
    await _db.into(_db.entries).insert(EntriesCompanion.insert(
          kind: EntryKind.values.byName(rec.kind),
          amount: rec.amount,
          fee: Value(rec.fee),
          accountId: from.id,
          toAccountId: Value(toId),
          category: Value(_category(rec)),
          title: rec.note,
          happenedAt: happened,
          source: m.source,
          trxId: Value(rec.trx.isEmpty ? null : rec.trx),
          needsCheck: Value(rec.chk),
          rawText: Value(maskNumbers(m.body)),
        ));
    out.added++;
    if (rec.chk) out.toCheck++;

    // Balance from the message, only if it is newer than what we know.
    if (rec.bal != null && rec.balOf.isNotEmpty && !rec.balOf.startsWith('Unknown')) {
      final acc = await _account(rec.balOf);
      if (acc.balanceAt == null || acc.balanceAt!.isBefore(happened)) {
        await (_db.update(_db.accounts)..where((a) => a.id.equals(acc.id)))
            .write(AccountsCompanion(balance: Value(rec.bal), balanceAt: Value(happened)));
      }
    }
  }

  /// People and education become Other until the user picks. Money-in keeps its own id.
  String _category(SmsRecord r) {
    if (r.kind == 'expense') return Category.values.any((c) => c.name == r.cat) ? r.cat : 'other';
    if (r.kind == 'income') return r.cat;
    return 'other';
  }

  Future<void> _saveUnreadable(RawSms m, SmsSkip why) async {
    final bank = banksIn(m.sender);
    final acc = await _account(bank.isEmpty ? 'Unknown bank' : bank.first);
    // Never lose a bank message silently: it waits on Please check with amount 0.
    await _db.into(_db.entries).insert(EntriesCompanion.insert(
          kind: EntryKind.expense,
          amount: 0,
          accountId: acc.id,
          title: why == SmsSkip.usd ? 'Foreign currency payment' : 'Message I could not read',
          happenedAt: m.at,
          source: EntrySource.sms,
          needsCheck: const Value(true),
          rawText: Value(maskNumbers(m.body)),
        ));
  }

  Future<List<(Entry, SmsRecord)>> _recentSms(DateTime around) async {
    final rows = await (_db.select(_db.entries)
          ..where((e) =>
              e.source.isIn([EntrySource.sms.name, EntrySource.email.name]) &
              e.amount.isBiggerThanValue(0) &
              e.happenedAt.isBiggerOrEqualValue(around.subtract(const Duration(days: 1))) &
              e.happenedAt.isSmallerOrEqualValue(around.add(const Duration(days: 1)))))
        .get();
    if (rows.isEmpty) return const [];
    final accounts = {for (final a in await _db.select(_db.accounts).get()) a.id: a};
    String nameOf(int? id) {
      final a = id == null ? null : accounts[id];
      if (a == null) return '';
      if (a.kind == AccountKind.cash) return 'Cash';
      if (a.bankId == 'unknown') return 'Unknown bank';
      return _banks.where((b) => b.id == a.bankId).firstOrNull?.name ?? a.bankId;
    }

    return [
      for (final e in rows)
        (
          e,
          SmsRecord(
            amount: e.amount,
            trx: e.trxId ?? '',
            src: 'sms',
            kind: e.kind.name,
            acct: nameOf(e.accountId),
            to: nameOf(e.toAccountId),
            note: e.title,
            cat: e.category,
            d: ymd(toDhaka(e.happenedAt)),
            t: hm(toDhaka(e.happenedAt)),
          )
        ),
    ];
  }

  /// The account for "Prime Bank ··8890", "bKash" or "Cash". Creates it when it is new.
  Future<Account> _account(String acct) async {
    if (acct == 'Cash') {
      return (_db.select(_db.accounts)..where((a) => a.kind.equals(AccountKind.cash.name))).getSingle();
    }
    final parts = acct.split(' ··');
    final last4 = parts.length > 1 ? parts[1] : null;
    final bank = matchBank(parts[0], _banks);
    final bankId = bank?.id ?? 'unknown';
    final same = await (_db.select(_db.accounts)
          ..where((a) => a.bankId.equals(bankId) & a.archived.equals(false)))
        .get();
    if (last4 != null) {
      final exact = same.where((a) => a.last4 == last4);
      if (exact.isNotEmpty) return exact.first;
      final blank = same.where((a) => a.last4 == null);
      if (blank.isNotEmpty) {
        final a = blank.first;
        await (_db.update(_db.accounts)..where((x) => x.id.equals(a.id))).write(AccountsCompanion(last4: Value(last4)));
        return a.copyWith(last4: Value(last4));
      }
    } else if (same.isNotEmpty) {
      return same.first;
    }
    final id = await _db.into(_db.accounts).insert(AccountsCompanion.insert(
          bankId: bankId,
          kind: bank != null && bank.isWallet ? AccountKind.wallet : AccountKind.bank,
          last4: Value(last4),
        ));
    return (_db.select(_db.accounts)..where((a) => a.id.equals(id))).getSingle();
  }
}
