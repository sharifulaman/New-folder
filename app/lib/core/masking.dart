/// Hide long numbers (phone, card, account) before anything is saved or shown.
/// 11-digit phone: 017•• ••11. Other long numbers: •••• 5611.
String maskNumbers(String s) => s.replaceAllMapped(RegExp(r'\d{9,}'), (m) {
      final d = m[0]!;
      if (d.length == 11) return '${d.substring(0, 3)}•• ••${d.substring(9)}';
      return '•••• ${d.substring(d.length - 4)}';
    });

/// Key for remembered answers: same person or shop gives the same key.
String ruleKey(String note) => maskNumbers(note).toLowerCase().trim();
