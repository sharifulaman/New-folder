import '../data/banks.dart';
import 'sms_parser.dart';

/// Rule 3: only bank and wallet SMS are read. Everything else is skipped and never stored.

String _norm(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ').trim();

/// Words that mark a sender or text as a bank. Sent to Kotlin, so the receiver can drop
/// other messages before anything is written down.
List<String> gateTokens(List<Bank> banks) {
  final out = <String>{
    ...parserBankNames.map(_norm),
    'বিকাশ', 'রকেট', 'উপায়', 'ব্র্যাক', 'প্রাইম', 'citytouch',
  };
  for (final b in banks) {
    out.add(_norm(b.name));
    out.add(_norm(b.id));
    if (b.letters.length >= 3) out.add(_norm(b.letters));
    out.addAll(b.senderHints.map(_norm));
  }
  out.removeWhere((t) => t.length < 3);
  return out.toList()..sort();
}

/// True when this message comes from a known bank or wallet.
bool isBankMessage(String sender, String body, List<Bank> banks) {
  if (banksIn(sender).isNotEmpty) return true;
  final s = ' ${_norm(sender)} ';
  for (final t in gateTokens(banks)) {
    if (s.contains(' $t ')) return true;
  }
  return banksIn(body).isNotEmpty && looksSms(body);
}

/// Finds the banks.json entry for a bank name the parser gave ("BRAC Bank", "bKash").
Bank? matchBank(String name, List<Bank> banks) {
  final n = _norm(name).replaceAll(' ', '');
  if (n.isEmpty) return null;
  for (final b in banks) {
    if (_norm(b.name).replaceAll(' ', '') == n) return b;
  }
  for (final b in banks) {
    if (_norm(b.id).replaceAll(' ', '') == n || _norm(b.letters).replaceAll(' ', '') == n) return b;
  }
  return null;
}
