import '../core/money.dart';

/// Dart version of reference/sms_parser.js. Same order of checks, same answers.
/// No Flutter and no database in here. Amounts are whole paisa.

enum SmsSkip { otp, usd, unknown }

class SmsRecord {
  SmsRecord({
    required this.amount,
    this.fee = 0,
    this.trx = '',
    this.src = 'sms',
    this.chk = false,
    this.to = '',
    this.note = '',
    this.cat = 'other',
    required this.d,
    required this.t,
    this.bal,
    this.acct = '',
    this.kind = '',
    this.balOf = '',
  });

  int amount;
  int fee;
  String trx;
  String src; // sms | typed
  bool chk; // true = ask the user
  String to;
  String note;
  String cat;
  String d; // Dhaka date, yyyy-MM-dd
  String t; // Dhaka time, HH:mm
  int? bal;
  String acct; // "bKash" or "Prime Bank ··8890"
  String kind; // expense | income | transfer
  String balOf;

  /// Same shape as the JS object (amounts in taka), used by the fixture tests.
  Map<String, Object?> toMap() => {
        'amount': amount / 100,
        'fee': fee / 100,
        'trx': trx,
        'src': src,
        'chk': chk,
        'to': to,
        'note': note,
        'cat': cat,
        'd': d,
        't': t,
        if (bal != null) 'bal': bal! / 100,
        'acct': acct,
        'kind': kind,
        'balOf': balOf,
      };
}

class SmsResult {
  const SmsResult.skip(this.skip) : record = null;
  const SmsResult.ok(SmsRecord this.record) : skip = null;
  final SmsSkip? skip;
  final SmsRecord? record;
}

RegExp _re(String src) => RegExp(src, caseSensitive: false);

final _banks = <(String, RegExp)>[
  ('bKash', _re(r'b-?kash|বিকাশ')),
  ('Nagad', _re(r'\bnagad\b')),
  ('Rocket', _re(r'\brocket\b|রকেট')),
  ('Upay', _re(r'\bupay\b|উপায়')),
  ('Pathao Pay', _re(r'pathao\s?pay')),
  ('BRAC Bank', _re(r'\bbrac\b|ব্র্যাক')),
  ('Prime Bank', _re(r'\bprime\s?bank\b|\b16218\b|প্রাইম')),
  ('NRBC Bank', _re(r'\bnrbc\b')),
  ('City Bank', _re(r'\bcity\s?bank\b|citytouch|\b16234\b')),
  ('Eastern Bank', _re(r'\bebl\b|eastern bank|\b16230\b')),
  ('Dutch-Bangla Bank', _re(r'\bdbbl\b|dutch.?bangla')),
  ('Islami Bank', _re(r'\bibbl\b|islami bank bangladesh')),
  ('Al-Arafah Islami Bank', _re(r'\baibl\b|al-?arafah')),
  ('Mutual Trust Bank', _re(r'\bmtb\b|mutual trust')),
  ('UCB', _re(r'\bucb\b|united commercial')),
  ('Standard Chartered', _re(r'\bscb\b|standard chartered')),
  ('Sonali Bank', _re(r'sonali')),
  ('Pubali Bank', _re(r'pubali')),
  ('Dhaka Bank', _re(r'dhaka bank')),
  ('Bank Asia', _re(r'bank asia')),
  ('Trust Bank', _re(r'(?<!mutual )trust bank')),
  ('Southeast Bank', _re(r'southeast')),
  ('Midland Bank', _re(r'midland')),
  ('NRB Bank', _re(r'\bnrb bank')),
  ('One Bank', _re(r'\bone bank\b')),
  ('Jamuna Bank', _re(r'jamuna')),
];

const _wallets = ['bKash', 'Nagad', 'Rocket', 'Upay', 'Pathao Pay'];

final _cats = <(String, RegExp)>[
  ('groceries', _re(r'super ?mart|super ?shop|super ?store|\bmart\b|shwapno|swapno|agora|meena ?bazar|unimart|chaldal|grocer|bazar|bazaar|kacha|বাজার|মুদি|চাল|সবজি|মাছ|মাংস|দুধ|\bmilk\b|\bfish\b|\brice\b')),
  ('food', _re(r'restaurant|cafe|coffee|kitchen|pizza|burger|biri?yani|foodpanda|foodi|lunch|dinner|breakfast|nasta|snack|\bfood\b|\btea\b|\bcha\b|খাবার|খাওয়া|দুপুর|নাস্তা|চা(?=\s|$)|কফি|বিরিয়ানি|লাঞ্চ|ডিনার')),
  ('transport', _re(r'rick?shaw|\bcng\b|\bbus\b|\bmetro\b|uber|pathao(?!\s?pay)|train|fuel|petrol|octane|filling|\bfare\b|taxi|\bvara\b|রিকশা|রিক্সা|সিএনজি|বাস(?=\s|$)|মেট্রো|উবার|ভাড়া|তেল|ট্রেন')),
  ('bills', _re(r'\bbill\b|desco|dpdc|wasa|titas|recharge|internet|wifi|electric|\bgas\b|\brent\b|robi|grameenphone|banglalink|airtel|topup|top-up|বিল|রিচার্জ|বিদ্যুৎ|গ্যাস|ইন্টারনেট|বাসা ভাড়া')),
  ('health', _re(r'pharma|hospital|clinic|doctor|diagnostic|medicine|lazz|ওষুধ|ঔষধ|ডাক্তার|হাসপাতাল|ফার্মেসি')),
  ('shopping', _re(r'daraz|fashion|aarong|cloth|shoe|\bbata\b|apex|electronics|gadget|shopping|\bshop\b|\bstore\b|কাপড়|জুতা|শপিং|জামা')),
  ('education', _re(r'school|college|university|tuition|\bbook|স্কুল|কলেজ|বই|টিউশন')),
  ('family', _re(r'family|mother|father|\bma\b|\bbaba\b|gift|পরিবার|মা(?=\s|$)|বাবা|উপহার')),
];

const _mon = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
const _cur = r'(?:Tk|BDT|৳|টাকা)\.?\s*:?\s*';
const _amt = r'([\d,]*\d(?:\.\d{1,2})?)';

String _p2(int n) => n.toString().padLeft(2, '0');
String _latin(String s) => toLatinDigits(s);
String _cat(String s) {
  for (final c in _cats) {
    if (c.$2.hasMatch(s)) return c.$1;
  }
  return 'other';
}

/// Names of every known bank or wallet found in [s].
List<String> banksIn(String s) => [for (final b in _banks) if (b.$2.hasMatch(s)) b.$1];

/// Parser bank names, for building the SMS gate.
List<String> get parserBankNames => [for (final b in _banks) b.$1];

String ymd(DateTime d) => '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
String hm(DateTime d) => '${_p2(d.hour)}:${_p2(d.minute)}';

/// [now] is Dhaka wall-clock time.
({String d, String t}) _when(String s, DateTime now) {
  var d = ymd(now), t = hm(now);
  var got = false;
  void ok(int y, int mo, int da) {
    y = y < 100 ? 2000 + y : y;
    if (mo >= 1 && mo <= 12 && da >= 1 && da <= 31) {
      d = '$y-${_p2(mo)}-${_p2(da)}';
      got = true;
    }
  }

  RegExpMatch? m;
  if ((m = RegExp(r'\b(\d{4})-(\d{1,2})-(\d{1,2})\b').firstMatch(s)) != null) {
    ok(int.parse(m!.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
  } else if ((m = RegExp(r'\b(\d{1,2})[\/.-](\d{1,2})[\/.-](\d{4}|\d{2})\b').firstMatch(s)) != null) {
    ok(int.parse(m!.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
  } else if ((m = _re(r'\b(\d{1,2})[\s-]?(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*[\s,-]*(\d{4}|\d{2})\b').firstMatch(s)) != null) {
    ok(int.parse(m!.group(3)!), _mon.indexOf(m.group(2)!.toLowerCase()) + 1, int.parse(m.group(1)!));
  }
  if ((m = _re(r'\b(\d{1,2}):(\d{2})(?::\d{2})?\s*([ap]m)?').firstMatch(s)) != null) {
    var h = int.parse(m!.group(1)!);
    final ap = m.group(3);
    if (ap != null) h = h % 12 + (RegExp('p', caseSensitive: false).hasMatch(ap) ? 12 : 0);
    if (h < 24) t = '${_p2(h)}:${m.group(2)}';
  } else if (got) {
    t = '12:00';
  }
  return (d: d, t: t);
}

/// One SMS in, one record out. A skip means it must not be saved.
SmsResult parseSms(String raw, DateTime now, [String sender = '']) {
  final s = _latin(raw).replaceAll(RegExp(r'\s+'), ' ').trim();
  if (_re(r'\bOTP\b|one.?time (?:pass|pin)|verification code|security code').hasMatch(s)) {
    return const SmsResult.skip(SmsSkip.otp);
  }
  final m = _re(_cur + _amt).firstMatch(s) ?? _re(_amt + r'\s*(?:Tk|BDT|টাকা)').firstMatch(s);
  final usd = _re(r'\b(?:USD|US\$)\s*[\d,.]+').firstMatch(s);
  if (usd != null && (m == null || usd.start < m.start)) return const SmsResult.skip(SmsSkip.usd);
  if (m == null || parsePaisa(m.group(1)!) == 0) return const SmsResult.skip(SmsSkip.unknown);

  String pick(String re) => _re(re).firstMatch(s)?.group(1)?.trim() ?? '';

  final w = _when(s, now);
  final o = SmsRecord(
    amount: parsePaisa(m.group(1)!),
    fee: parsePaisa(pick(r'(?:fee|charge):?\s*' + _cur + _amt)),
    trx: pick(r'(?:Trx|Txn|Trans(?:action)?)\s?ID:?\s*([A-Z0-9]{6,})'),
    d: w.d,
    t: w.t,
  );
  final balText = pick(r'(?:balance|bal|c\/b)(?: is)?\.?\s*:?\s*(?:Tk|BDT)?\.?\s*' + _amt);
  if (balText.isNotEmpty) o.bal = parsePaisa(balText);
  final last4 = pick(r'(?:a\/?c|acc(?:oun)?t|card)[^a-z\d*]{0,4}(?:no\.?\s*)?[\dx*.]*?[*x.]+(\d{3,4})\b');
  final all = banksIn(s);
  final walletMsg = _re('TrxID').hasMatch(s) && _re('Fee').hasMatch(s) && last4.isEmpty;
  final named = sender.isEmpty ? '' : (banksIn(sender).isNotEmpty ? banksIn(sender).first : sender);
  var me = named.isNotEmpty
      ? named
      : (walletMsg
          ? 'bKash'
          : _re('TxnID').hasMatch(s)
              ? 'Nagad'
              : (all.isNotEmpty ? all.first : ''));
  if (me.isEmpty) {
    me = 'Unknown bank';
    o.chk = true;
  }
  o.acct = me + (last4.isNotEmpty ? ' ··$last4' : '');
  final other = all.where((b) => b != me).isEmpty ? '' : all.firstWhere((b) => b != me);
  final isW = _wallets.contains(me);
  const tail = r'(?:\s+(?:is\s+)?success|\s+on\s+\d|\.\s|\.$|,|\s+using|\s+Fee|\s+Ref|$)';

  void as(String kind, {String? to, String? acct, String? note, String? cat, bool? chk}) {
    o.kind = kind;
    if (to != null) o.to = to;
    if (acct != null) o.acct = acct;
    if (note != null) o.note = note;
    if (cat != null) o.cat = cat;
    if (chk != null) o.chk = chk;
  }

  bool has(String re) => _re(re).hasMatch(s);

  if (has(r'revers|refund')) {
    as('income', cat: 'refund', note: 'Refund', chk: true);
  } else if (isW && has(r'received deposit|add(?:ed)? money')) {
    as('transfer', to: o.acct, acct: other.isEmpty ? 'Unknown bank' : other, chk: o.chk || other.isEmpty, note: 'Bank to wallet');
  } else if (has(r'cash ?out|withdraw')) {
    final atm = pick(r'from ([^.]*?\bATM\b[^.]*)')
        .replaceFirst(_re(r'^.*\bfrom '), '')
        .replaceFirst(_re(r'\s+on\s+\d.*$'), '');
    as('transfer', to: 'Cash', note: atm.isNotEmpty ? atm : (isW ? 'Cash out' : 'ATM withdrawal'));
  } else if (has(r'cash ?in\b')) {
    as('transfer', to: o.acct, acct: 'Cash', note: 'Cash in');
  } else if (has(r'recharge') && !has(r'received')) {
    as('expense', cat: 'bills', note: 'Mobile recharge');
  } else if (has(r'bill') && has(r'(?:paid|payment|successful)') && !has(r'card bill|received')) {
    final biller = pick(r'(?:to|for|biller:?) (.+?)' + tail);
    as('expense', cat: 'bills', note: biller.isNotEmpty ? biller : 'Bill');
  } else if (has(r'send money|sent to')) {
    final who = pick(r'\bto ([\dX*+]{5,}|.+?)' + tail);
    as('expense', cat: 'people', note: 'To ${who.isNotEmpty ? who : 'someone'}', chk: true);
  } else if (has(r'payment .*(?:received|credited)|card bill|towards your (?:credit )?card')) {
    as('transfer', to: o.acct, acct: 'Unknown bank', note: 'Credit card bill', chk: true);
  } else if (has(r'transacted|purchase|\bspent\b|\bPOS\b|payment|\bpaid\b')) {
    final shop = pick(r'\b(?:at|to) (?!\d{1,2}[:/-])(.+?)' + tail);
    as('expense', note: shop.isNotEmpty ? shop : 'Purchase', cat: _cat(shop), chk: o.chk || shop.isEmpty);
  } else if (has(r'received|credited|deposit|remittance|cashback')) {
    final from = pick(r'\bfrom ([\dX*+]{5,}|.+?)' + tail);
    as('income', cat: has('salary') ? 'salary' : 'received', note: from.isNotEmpty ? from : 'Received', chk: true);
  } else if (has(r'debited|\bDR\b|transferred')) {
    final wal = _wallets.where((b) => b != me && all.contains(b));
    if (wal.isNotEmpty) {
      as('transfer', to: wal.first, note: 'Bank to wallet');
    } else {
      as('expense', note: 'Debited', chk: true);
    }
  } else {
    return const SmsResult.skip(SmsSkip.unknown);
  }
  o.balOf = balText.isNotEmpty
      ? (o.kind == 'transfer' && RegExp(r'to wallet|Cash in|card bill').hasMatch(o.note) && o.to.startsWith(me) ? o.to : o.acct)
      : '';
  return SmsResult.ok(o);
}

/// "lunch 250 bkash", "রিকশা ৮০ টাকা", "salary 50,000 received". Used by voice and typing later.
SmsResult parseQuick(String raw, DateTime now) {
  final s = _latin(raw).replaceAll(RegExp(r'\s+'), ' ').trim();
  final m = _re(r'(\d[\d,]*(?:\.\d+)?)\s*(k\b|hajar|hazar|thousand|হাজার|lakh|lac|লাখ)?').firstMatch(s);
  if (m == null) return const SmsResult.skip(SmsSkip.unknown);
  final unit = m.group(2);
  final mul = unit == null ? 1 : (_re(r'lakh|lac|লাখ').hasMatch(unit) ? 100000 : 1000);
  final amount = parsePaisa(m.group(1)!) * mul;
  if (amount == 0) return const SmsResult.skip(SmsSkip.unknown);
  var day = now;
  if (_re(r'yesterday|gotokal|গতকাল').hasMatch(s)) day = day.subtract(const Duration(days: 1));
  var rest = '${s.substring(0, m.start)} ${s.substring(m.end)}';
  final names = banksIn(rest);
  final nagadBn = RegExp('নগদ').hasMatch(rest);
  final inc = _re(r'salary|received|income|\bgot\b|\bpelam\b|বেতন|পেলাম|পেয়েছি|আয়').hasMatch(rest);
  final draw = _re(r'cash ?out|withdr|\batm\b|তুললাম|তুলেছি').hasMatch(rest);
  rest = rest.replaceAll(
      _re(r'\b(taka|tk|bdt|from|by|with|using|via|cash|yesterday|gotokal|today|aj|for|spent|paid|on|theke|diye)\b|টাকা|টাকার|৳|গতকাল|আজকে|আজ|দিয়ে|থেকে|নগদে|নগদ|বিকাশে|বিকাশ'),
      ' ');
  for (final b in _banks) {
    rest = rest.replaceFirst(b.$2, ' ');
  }
  rest = rest.replaceFirst(RegExp(r'\s*[.।,!]+\s*$'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  final acct = names.isNotEmpty ? names.first : 'Cash';
  SmsRecord base() => SmsRecord(amount: amount, src: 'typed', d: ymd(day), t: hm(now), acct: acct);
  if (draw && names.isNotEmpty) {
    return SmsResult.ok(base()..kind = 'transfer'..to = 'Cash'..note = 'Cash withdrawal');
  }
  if (inc) {
    return SmsResult.ok(base()
      ..kind = 'income'
      ..cat = _re(r'salary|বেতন').hasMatch(s) ? 'salary' : 'received'
      ..note = rest.isEmpty ? 'Income' : rest);
  }
  return SmsResult.ok(base()
    ..kind = 'expense'
    ..cat = _cat(rest)
    ..note = rest.isEmpty ? 'Expense' : rest
    ..chk = rest.isEmpty || (nagadBn && names.isEmpty && RegExp('নগদ থেকে').hasMatch(s)));
}

/// Looks like a bank message (as opposed to a quick typed line).
bool looksSms(String s) => _re(r'balance|trxid|txnid|a\/c|card\s?#|successful|debited|credited|withdrawn|transacted|\botp\b|verification code|helpline').hasMatch(s);

int _mins(SmsRecord x) {
  final dd = x.d.split('-'), tt = x.t.split(':');
  return DateTime.utc(int.parse(dd[0]), int.parse(dd[1]), int.parse(dd[2]), int.parse(tt[0]), int.parse(tt[1]))
          .millisecondsSinceEpoch ~/
      60000;
}

String bankOf(String a) => a.split(' ··').first;

/// The same payment reported twice (SMS from both sides, or the same SMS again).
SmsRecord? findTwin(SmsRecord r, List<SmsRecord> list) {
  for (final x in list) {
    if (r.trx.isNotEmpty && x.trx.isNotEmpty) {
      if (r.trx == x.trx) return x;
      continue;
    }
    if (r.src != 'sms' || x.src != 'sms' || x.amount != r.amount || (_mins(x) - _mins(r)).abs() > 15) continue;
    if (x.kind == r.kind) {
      if (bankOf(x.acct) == bankOf(r.acct) &&
          bankOf(x.to) == bankOf(r.to) &&
          (r.kind == 'transfer' || (x.t == r.t && x.note == r.note))) {
        return x;
      }
      continue;
    }
    final tr = x.kind == 'transfer' ? x : r;
    final o = identical(tr, x) ? r : x;
    if (tr.kind == 'transfer' &&
        (o.kind == 'expense' ? bankOf(tr.acct) == bankOf(o.acct) : bankOf(tr.to) == bankOf(o.acct)) &&
        RegExp(r'^(Debited|Received|Purchase)$').hasMatch(o.note)) {
      return x;
    }
  }
  return null;
}
