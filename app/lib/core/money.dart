/// Money helpers. All amounts in the app are whole paisa (int). Never double.
const bnDigits = '০১২৩৪৫৬৭৮৯';

String toBanglaDigits(String s) =>
    s.replaceAllMapped(RegExp(r'\d'), (m) => bnDigits[int.parse(m[0]!)]);

/// Indian grouping: 1,20,500. Paisa shown only when not zero.
String groupIndian(int paisa) {
  final negative = paisa < 0;
  final abs = paisa.abs();
  final taka = (abs ~/ 100).toString();
  final rest = abs % 100;
  var out = taka;
  if (taka.length > 3) {
    final last3 = taka.substring(taka.length - 3);
    var head = taka.substring(0, taka.length - 3);
    final parts = <String>[];
    while (head.length > 2) {
      parts.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    if (head.isNotEmpty) parts.insert(0, head);
    out = '${parts.join(',')},$last3';
  }
  if (rest != 0) out = '$out.${rest.toString().padLeft(2, '0')}';
  return negative ? '-$out' : out;
}

/// "1,20,500" in English or "১,২০,৫০০" in Bangla.
String formatNumber(int paisa, {bool bangla = false}) {
  final s = groupIndian(paisa);
  return bangla ? toBanglaDigits(s) : s;
}

/// "Tk 1,20,500" or "৳১,২০,৫০০".
String formatTk(int paisa, {bool bangla = false}) =>
    bangla ? '৳${formatNumber(paisa, bangla: true)}' : 'Tk ${formatNumber(paisa)}';

/// Typed text like "1,250.5" to paisa. Returns 0 for empty or bad input.
int parsePaisa(String text) {
  final clean = toLatinDigits(text).replaceAll(',', '').trim();
  if (clean.isEmpty || clean == '.') return 0;
  final parts = clean.split('.');
  final taka = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
  var paisa = 0;
  if (parts.length > 1) {
    final frac = parts[1].padRight(2, '0').substring(0, 2);
    paisa = int.tryParse(frac) ?? 0;
  }
  return taka * 100 + paisa;
}

String toLatinDigits(String s) => s.replaceAllMapped(
    RegExp('[০-৯]'), (m) => bnDigits.indexOf(m[0]!).toString());

/// Whole taka, rounded. For charts and lists: "9,010".
String formatWhole(int paisa, {bool bangla = false}) =>
    formatNumber(((paisa + (paisa < 0 ? -50 : 50)) ~/ 100) * 100, bangla: bangla);
