import 'dart:typed_data';

import '../data/database.dart';
import 'categories.dart';

String _esc(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

Uint8List exportCsv(List<Entry> entries, String Function(int accountId) accountName) {
  final buf = StringBuffer();
  buf.writeln('Date,Category,Title,Amount (Tk),Account,Source');
  for (final e in entries) {
    final date = e.happenedAt.toLocal().toString().substring(0, 16);
    final cat = Category.fromId(e.category).en;
    final amount = (e.amount / 100).toStringAsFixed(2);
    buf.writeln('${_esc(date)},${_esc(cat)},${_esc(e.title)},$amount,${_esc(accountName(e.accountId))},${e.source.name}');
  }
  return Uint8List.fromList(buf.toString().codeUnits);
}
