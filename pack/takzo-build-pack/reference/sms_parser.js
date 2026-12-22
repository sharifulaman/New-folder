// Takzo message reader. No page or network code here, so the Android app can reuse it as it is.
(function (root) {
  const BANKS = [
    ['bKash', /b-?kash|বিকাশ/i], ['Nagad', /\bnagad\b/i], ['Rocket', /\brocket\b|রকেট/i], ['Upay', /\bupay\b|উপায়/i],
    ['Pathao Pay', /pathao\s?pay/i], ['BRAC Bank', /\bbrac\b|ব্র্যাক/i], ['Prime Bank', /\bprime\s?bank\b|\b16218\b|প্রাইম/i],
    ['NRBC Bank', /\bnrbc\b/i], ['City Bank', /\bcity\s?bank\b|citytouch|\b16234\b/i], ['Eastern Bank', /\bebl\b|eastern bank|\b16230\b/i],
    ['Dutch-Bangla Bank', /\bdbbl\b|dutch.?bangla/i], ['Islami Bank', /\bibbl\b|islami bank bangladesh/i], ['Al-Arafah Islami Bank', /\baibl\b|al-?arafah/i],
    ['Mutual Trust Bank', /\bmtb\b|mutual trust/i], ['UCB', /\bucb\b|united commercial/i], ['Standard Chartered', /\bscb\b|standard chartered/i],
    ['Sonali Bank', /sonali/i], ['Pubali Bank', /pubali/i], ['Dhaka Bank', /dhaka bank/i], ['Bank Asia', /bank asia/i], ['Trust Bank', /(?<!mutual )trust bank/i],
    ['Southeast Bank', /southeast/i], ['Midland Bank', /midland/i], ['NRB Bank', /\bnrb bank/i], ['One Bank', /\bone bank\b/i], ['Jamuna Bank', /jamuna/i]
  ];
  const WALLETS = ['bKash', 'Nagad', 'Rocket', 'Upay', 'Pathao Pay'];
  const CATS = [
    ['groceries', /super ?mart|super ?shop|super ?store|\bmart\b|shwapno|swapno|agora|meena ?bazar|unimart|chaldal|grocer|bazar|bazaar|kacha|বাজার|মুদি|চাল|সবজি|মাছ|মাংস|দুধ|\bmilk\b|\bfish\b|\brice\b/i],
    ['food', /restaurant|cafe|coffee|kitchen|pizza|burger|biri?yani|foodpanda|foodi|lunch|dinner|breakfast|nasta|snack|\bfood\b|\btea\b|\bcha\b|খাবার|খাওয়া|দুপুর|নাস্তা|চা(?=\s|$)|কফি|বিরিয়ানি|লাঞ্চ|ডিনার/i],
    ['transport', /rick?shaw|\bcng\b|\bbus\b|\bmetro\b|uber|pathao(?!\s?pay)|train|fuel|petrol|octane|filling|\bfare\b|taxi|\bvara\b|রিকশা|রিক্সা|সিএনজি|বাস(?=\s|$)|মেট্রো|উবার|ভাড়া|তেল|ট্রেন/i],
    ['bills', /\bbill\b|desco|dpdc|wasa|titas|recharge|internet|wifi|electric|\bgas\b|\brent\b|robi|grameenphone|banglalink|airtel|topup|top-up|বিল|রিচার্জ|বিদ্যুৎ|গ্যাস|ইন্টারনেট|বাসা ভাড়া/i],
    ['health', /pharma|hospital|clinic|doctor|diagnostic|medicine|lazz|ওষুধ|ঔষধ|ডাক্তার|হাসপাতাল|ফার্মেসি/i],
    ['shopping', /daraz|fashion|aarong|cloth|shoe|\bbata\b|apex|electronics|gadget|shopping|\bshop\b|\bstore\b|কাপড়|জুতা|শপিং|জামা/i],
    ['education', /school|college|university|tuition|\bbook|স্কুল|কলেজ|বই|টিউশন/i],
    ['family', /family|mother|father|\bma\b|\bbaba\b|gift|পরিবার|মা(?=\s|$)|বাবা|উপহার/i]
  ];
  const MON = 'jan feb mar apr may jun jul aug sep oct nov dec'.split(' ');
  const p2 = n => String(n).padStart(2, '0');
  const latin = s => s.replace(/[০-৯]/g, c => '০১২৩৪৫৬৭৮৯'.indexOf(c));
  const num = s => parseFloat(String(s).replace(/,/g, ''));
  const CUR = '(?:Tk|BDT|৳|টাকা)\\.?\\s*:?\\s*', AMT = '([\\d,]*\\d(?:\\.\\d{1,2})?)';
  const cat = s => (CATS.find(c => c[1].test(s)) || ['other'])[0];
  const banksIn = s => BANKS.filter(b => b[1].test(s)).map(b => b[0]);
  const ymd = d => d.getFullYear() + '-' + p2(d.getMonth() + 1) + '-' + p2(d.getDate());
  const hm = d => p2(d.getHours()) + ':' + p2(d.getMinutes());

  function when(s, now) {
    let d = ymd(now), t = hm(now), got = false, m;
    const ok = (y, mo, da) => { y = +y < 100 ? 2000 + +y : +y; if (mo >= 1 && mo <= 12 && da >= 1 && da <= 31) { d = y + '-' + p2(mo) + '-' + p2(da); got = true; } };
    if (m = s.match(/\b(\d{4})-(\d{1,2})-(\d{1,2})\b/)) ok(m[1], +m[2], +m[3]);
    else if (m = s.match(/\b(\d{1,2})[\/.-](\d{1,2})[\/.-](\d{4}|\d{2})\b/)) ok(m[3], +m[2], +m[1]);
    else if (m = s.match(/\b(\d{1,2})[\s-]?(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*[\s,-]*(\d{4}|\d{2})\b/i)) ok(m[3], MON.indexOf(m[2].toLowerCase()) + 1, +m[1]);
    if (m = s.match(/\b(\d{1,2}):(\d{2})(?::\d{2})?\s*([ap]m)?/i)) {
      let h = +m[1]; if (m[3]) h = h % 12 + (/p/i.test(m[3]) ? 12 : 0);
      if (h < 24) t = p2(h) + ':' + m[2];
    } else if (got) t = '12:00';
    return { d, t };
  }

  // One SMS in, one record out. Returns {skip:'otp'|'usd'|'unknown'} when it must not be saved.
  function sms(raw, now, sender) {
    const s = latin(raw).replace(/\s+/g, ' ').trim();
    if (/\bOTP\b|one.?time (?:pass|pin)|verification code|security code/i.test(s)) return { skip: 'otp' };
    const m = s.match(new RegExp(CUR + AMT, 'i')) || s.match(new RegExp(AMT + '\\s*(?:Tk|BDT|টাকা)', 'i'));
    const usd = s.match(/\b(?:USD|US\$)\s*[\d,.]+/i);
    if (usd && (!m || usd.index < m.index)) return { skip: 'usd' };
    if (!m || !num(m[1])) return { skip: 'unknown' };
    const pick = re => { const x = s.match(new RegExp(re, 'i')); return x ? x[1].trim() : ''; };
    const o = { amount: num(m[1]), fee: num(pick('(?:fee|charge):?\\s*' + CUR + AMT)) || 0, trx: pick('(?:Trx|Txn|Trans(?:action)?)\\s?ID:?\\s*([A-Z0-9]{6,})'), src: 'sms', chk: false, to: '', note: '', cat: 'other', ...when(s, now) };
    const bal = pick('(?:balance|bal|c\\/b)(?: is)?\\.?\\s*:?\\s*(?:Tk|BDT)?\\.?\\s*' + AMT); if (bal) o.bal = num(bal);
    const last4 = pick('(?:a\\/?c|acc(?:oun)?t|card)[^a-z\\d*]{0,4}(?:no\\.?\\s*)?[\\dx*.]*?[*x.]+(\\d{3,4})\\b');
    const all = banksIn(s), walletMsg = /TrxID/i.test(s) && /Fee/i.test(s) && !last4;
    const named = sender ? banksIn(sender)[0] || sender : '';
    let me = named || (walletMsg ? 'bKash' : /TxnID/i.test(s) ? 'Nagad' : all[0] || '');
    if (!me) { me = 'Unknown bank'; o.chk = true; }
    o.acct = me + (last4 ? ' ··' + last4 : '');
    const other = all.find(b => b !== me) || '';
    const isW = WALLETS.includes(me), tail = '(?:\\s+(?:is\\s+)?success|\\s+on\\s+\\d|\\.\\s|\\.$|,|\\s+using|\\s+Fee|\\s+Ref|$)';
    const as = (kind, x) => Object.assign(o, { kind }, x);

    if (/revers|refund/i.test(s)) as('income', { cat: 'refund', note: 'Refund', chk: true });
    else if (isW && /received deposit|add(?:ed)? money/i.test(s)) as('transfer', { to: o.acct, acct: other || 'Unknown bank', chk: o.chk || !other, note: 'Bank to wallet' });
    else if (/cash ?out|withdraw/i.test(s)) as('transfer', { to: 'Cash', note: pick('from ([^.]*?\\bATM\\b[^.]*)').replace(/^.*\bfrom /i, '').replace(/\s+on\s+\d.*$/i, '') || (isW ? 'Cash out' : 'ATM withdrawal') });
    else if (/cash ?in\b/i.test(s)) as('transfer', { to: o.acct, acct: 'Cash', note: 'Cash in' });
    else if (/recharge/i.test(s) && !/received/i.test(s)) as('expense', { cat: 'bills', note: 'Mobile recharge' });
    else if (/bill/i.test(s) && /(?:paid|payment|successful)/i.test(s) && !/card bill|received/i.test(s)) as('expense', { cat: 'bills', note: pick('(?:to|for|biller:?) (.+?)' + tail) || 'Bill' });
    else if (/send money|sent to/i.test(s)) as('expense', { cat: 'people', note: 'To ' + (pick('\\bto ([\\dX*+]{5,}|.+?)' + tail) || 'someone'), chk: true });
    else if (/payment .*(?:received|credited)|card bill|towards your (?:credit )?card/i.test(s)) as('transfer', { to: o.acct, acct: 'Unknown bank', note: 'Credit card bill', chk: true });
    else if (/transacted|purchase|\bspent\b|\bPOS\b|payment|\bpaid\b/i.test(s)) {
      const shop = pick('\\b(?:at|to) (?!\\d{1,2}[:/-])(.+?)' + tail);
      as('expense', { note: shop || 'Purchase', cat: cat(shop), chk: o.chk || !shop });
    } else if (/received|credited|deposit|remittance|cashback/i.test(s)) as('income', { cat: /salary/i.test(s) ? 'salary' : 'received', note: pick('\\bfrom ([\\dX*+]{5,}|.+?)' + tail) || 'Received', chk: true });
    else if (/debited|\bDR\b|transferred/i.test(s)) {
      const w = WALLETS.find(b => b !== me && all.includes(b));
      w ? as('transfer', { to: w, note: 'Bank to wallet' }) : as('expense', { note: 'Debited', chk: true });
    } else return { skip: 'unknown' };
    o.balOf = bal ? (o.kind === 'transfer' && /to wallet|Cash in|card bill/.test(o.note) && o.to.startsWith(me) ? o.to : o.acct) : '';
    return o;
  }

  // "lunch 250 bkash", "রিকশা ৮০ টাকা", "salary 50,000 received"
  function quick(raw, now) {
    const s = latin(raw).replace(/\s+/g, ' ').trim();
    const m = s.match(/(\d[\d,]*(?:\.\d+)?)\s*(k\b|hajar|hazar|thousand|হাজার|lakh|lac|লাখ)?/i);
    if (!m) return { skip: 'unknown' };
    const mul = !m[2] ? 1 : /lakh|lac|লাখ/i.test(m[2]) ? 1e5 : 1e3, amount = num(m[1]) * mul;
    if (!amount) return { skip: 'unknown' };
    const day = new Date(now); if (/yesterday|gotokal|গতকাল/i.test(s)) day.setDate(day.getDate() - 1);
    let rest = (s.slice(0, m.index) + ' ' + s.slice(m.index + m[0].length));
    const names = banksIn(rest), nagadBn = /নগদ/.test(rest);
    const inc = /salary|received|income|\bgot\b|\bpelam\b|বেতন|পেলাম|পেয়েছি|আয়/i.test(rest), draw = /cash ?out|withdr|\batm\b|তুললাম|তুলেছি/i.test(rest);
    rest = rest.replace(/\b(taka|tk|bdt|from|by|with|using|via|cash|yesterday|gotokal|today|aj|for|spent|paid|on|theke|diye)\b|টাকা|টাকার|৳|গতকাল|আজকে|আজ|দিয়ে|থেকে|নগদে|নগদ|বিকাশে|বিকাশ/gi, ' ');
    for (const b of BANKS) rest = rest.replace(b[1], ' ');
    rest = rest.replace(/\s*[.।,!]+\s*$/, '').replace(/\s+/g, ' ').trim();
    const acct = names[0] || 'Cash', base = { amount, fee: 0, trx: '', src: 'typed', chk: false, to: '', d: ymd(day), t: hm(now), balOf: '' };
    if (draw && names[0]) return { ...base, kind: 'transfer', acct, to: 'Cash', cat: 'other', note: 'Cash withdrawal' };
    if (inc) return { ...base, kind: 'income', acct, cat: /salary|বেতন/i.test(s) ? 'salary' : 'received', note: rest || 'Income' };
    return { ...base, kind: 'expense', acct, cat: cat(rest), note: rest || 'Expense', chk: !rest || (nagadBn && !names[0] && /নগদ থেকে/.test(s)) };
  }

  const looksSms = s => /balance|trxid|txnid|a\/c|card\s?#|successful|debited|credited|withdrawn|transacted|\botp\b|verification code|helpline/i.test(s);

  // A whole paste: several SMS separated by a blank line, or one quick entry per line.
  function read(text, now, sender) {
    const out = [];
    for (const block of String(text).split(/\n\s*\n/)) {
      if (!block.trim()) continue;
      if (looksSms(block)) { out.push({ text: block.trim(), rec: sms(block, now, sender) }); continue; }
      for (const line of block.split(/\n|;|।|,(?!\d)/)) if (line.trim()) out.push({ text: line.trim(), rec: quick(line, now) });
    }
    return out;
  }

  const mins = x => { const [y, m, d] = x.d.split('-'), [h, i] = x.t.split(':'); return Date.UTC(y, m - 1, d, h, i) / 6e4; };
  const bankOf = a => a.split(' ··')[0];
  // The same payment reported twice (SMS from both sides, or the same SMS pasted again).
  function twin(r, list) {
    return list.find(x => {
      if (r.trx && x.trx) return r.trx === x.trx;
      if (r.src !== 'sms' || x.src !== 'sms' || Math.abs(x.amount - r.amount) > .001 || Math.abs(mins(x) - mins(r)) > 15) return false;
      if (x.kind === r.kind) return bankOf(x.acct) === bankOf(r.acct) && bankOf(x.to) === bankOf(r.to) && (r.kind === 'transfer' || (x.t === r.t && x.note === r.note));
      const tr = x.kind === 'transfer' ? x : r, o = tr === x ? r : x;
      return tr.kind === 'transfer' && (o.kind === 'expense' ? bankOf(tr.acct) === bankOf(o.acct) : bankOf(tr.to) === bankOf(o.acct)) && /^(Debited|Received|Purchase)$/.test(o.note);
    });
  }
  const spend = x => (x.kind === 'expense' ? x.amount : 0) + (x.fee || 0);
  const api = { read, sms, quick, twin, spend, ymd, hm, mins, bankOf, BANKS: BANKS.map(b => b[0]) };
  if (typeof module !== 'undefined') module.exports = api; else root.TakzoSms = api;
})(this);
