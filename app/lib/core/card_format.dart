/// Card number helpers. Pure code.

/// Digits only.
String cardDigits(String s) => s.replaceAll(RegExp(r'\D'), '');

/// 12 to 19 digits, which covers every card network.
bool validCardNumber(String s) {
  final d = cardDigits(s);
  return d.length >= 12 && d.length <= 19;
}

/// "1234567890128890" -> "1234 5678 9012 8890".
String groupCardNumber(String digits) {
  final d = cardDigits(digits);
  return [for (var i = 0; i < d.length; i += 4) d.substring(i, i + 4 > d.length ? d.length : i + 4)].join(' ');
}

/// What shows while the card is hidden: only the last 4.
String hiddenCardNumber(String last4) => '•••• •••• •••• $last4';

/// "9/29", "09-29", "0929" -> "09/29". Null when it is not a month and year.
String? normalizeExpiry(String s) {
  final m = RegExp(r'^\s*(\d{1,2})\s*[/\-.]?\s*(\d{2})\s*$').firstMatch(s);
  if (m == null) return null;
  final mm = int.parse(m.group(1)!);
  if (mm < 1 || mm > 12) return null;
  return '${mm.toString().padLeft(2, '0')}/${m.group(2)}';
}

/// "5" -> "5th", "22" -> "22nd".
String dayOrdinal(int d) {
  if (d % 100 >= 11 && d % 100 <= 13) return '${d}th';
  return '$d${switch (d % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' }}';
}
