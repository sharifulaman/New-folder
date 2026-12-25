import '../core/categories.dart';

/// A line item extracted from a receipt.
class ReceiptItem {
  ReceiptItem({required this.name, required this.amountPaisa, this.category = Category.other});
  String name;
  int amountPaisa;
  Category category;
}

/// Result of parsing OCR text from a receipt.
class ReceiptResult {
  final List<ReceiptItem> items;
  final String? shopName;
  final DateTime? date;
  final int? totalPaisa;

  ReceiptResult({this.items = const [], this.shopName, this.date, this.totalPaisa});
}

/// Parses OCR text from a receipt into structured items.
ReceiptResult parseReceipt(String text) {
  final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
  final items = <ReceiptItem>[];
  String? shop;
  int? total;
  DateTime? date;

  final amountRe = RegExp(r'(\d[\d,]*\.?\d*)\s*$');
  final dateRe = RegExp(r'(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})');
  final totalRe = RegExp(r'(?:total|মোট|grand\s*total|net|payable|due)\s*[:=]?\s*(?:tk\.?|৳|bdt)?\s*(\d[\d,]*\.?\d*)', caseSensitive: false);
  final shopRe = RegExp(r'^[A-Z][A-Za-z\s&]+$');

  for (final line in lines) {
    // Try to extract date
    final dm = dateRe.firstMatch(line);
    if (dm != null && date == null) {
      final d = int.tryParse(dm.group(1)!) ?? 1;
      final m = int.tryParse(dm.group(2)!) ?? 1;
      var y = int.tryParse(dm.group(3)!) ?? 2026;
      if (y < 100) y += 2000;
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        date = DateTime(y, m, d);
      }
    }

    // Try total
    final tm = totalRe.firstMatch(line);
    if (tm != null) {
      total = _parsePaisa(tm.group(1)!);
      continue;
    }

    // Shop name: usually the first line in all caps
    if (shop == null && shopRe.hasMatch(line) && line.length > 3 && line.length < 50) {
      shop = line;
      continue;
    }

    // Item lines: text followed by an amount
    final am = amountRe.firstMatch(line);
    if (am != null) {
      final name = line.substring(0, am.start).replaceAll(RegExp(r'[.,:]+$'), '').trim();
      final paisa = _parsePaisa(am.group(1)!);
      if (paisa > 0 && name.isNotEmpty && name.length < 60) {
        items.add(ReceiptItem(
          name: name,
          amountPaisa: paisa,
          category: _guessCategory(name),
        ));
      }
    }
  }

  return ReceiptResult(items: items, shopName: shop, date: date, totalPaisa: total);
}

int _parsePaisa(String s) {
  final clean = s.replaceAll(',', '');
  final d = double.tryParse(clean);
  if (d == null) return 0;
  return (d * 100).round();
}

Category _guessCategory(String name) {
  final l = name.toLowerCase();
  if (_any(l, ['rice', 'ভাত', 'oil', 'তেল', 'salt', 'লবণ', 'sugar', 'চিনি', 'dal', 'ডাল', 'egg', 'ডিম', 'milk', 'দুধ', 'flour', 'আটা', 'onion', 'পেঁয়াজ'])) return Category.groceries;
  if (_any(l, ['tea', 'চা', 'coffee', 'কফি', 'pizza', 'burger', 'chicken', 'মুরগি', 'fish', 'মাছ', 'biryani', 'বিরিয়ানি', 'lunch', 'dinner', 'breakfast', 'snack', 'juice'])) return Category.food;
  if (_any(l, ['uber', 'pathao', 'cng', 'bus', 'rickshaw', 'রিকশা', 'petrol', 'fuel'])) return Category.transport;
  if (_any(l, ['electric', 'desco', 'gas', 'water', 'internet', 'wifi', 'recharge', 'mobile'])) return Category.bills;
  if (_any(l, ['shirt', 'pant', 'shoe', 'dress', 'cloth', 'জামা'])) return Category.shopping;
  if (_any(l, ['doctor', 'medicine', 'ওষুধ', 'pharmacy', 'hospital', 'lab', 'test'])) return Category.health;
  return Category.other;
}

bool _any(String text, List<String> words) => words.any((w) => text.contains(w));
