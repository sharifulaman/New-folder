import 'package:flutter/material.dart';

/// The 8 spending categories. Colours are fixed in every theme and mode.
enum Category {
  groceries('Groceries', 'বাজার', Color(0xFF1B6FBF), Color(0xFFE3F1FF), Color(0xFF0B5394), Icons.shopping_cart_outlined),
  food('Food', 'খাবার', Color(0xFFC9500F), Color(0xFFFFE9DC), Color(0xFFA33C06), Icons.restaurant_outlined),
  transport('Transport', 'যাতায়াত', Color(0xFF0B7A5E), Color(0xFFFFF3C9), Color(0xFF7A5600), Icons.two_wheeler_outlined),
  bills('Bills', 'বিল', Color(0xFF6B47D1), Color(0xFFECE7FF), Color(0xFF4B35A8), Icons.receipt_long_outlined),
  shopping('Shopping', 'কেনাকাটা', Color(0xFFC42873), Color(0xFFFFE3EE), Color(0xFFA3195B), Icons.shopping_bag_outlined),
  health('Health', 'স্বাস্থ্য', Color(0xFFA61B1B), Color(0xFFFFE3E3), Color(0xFFA61B1B), Icons.favorite_border),
  family('Family', 'পরিবার', Color(0xFF0B5F52), Color(0xFFDDF5F0), Color(0xFF0B5F52), Icons.group_outlined),
  other('Other', 'অন্যান্য', Color(0xFF3B4560), Color(0xFFEDF0F7), Color(0xFF3B4560), Icons.more_horiz);

  const Category(this.en, this.bn, this.solid, this.tint, this.iconColor, this.icon);
  final String en;
  final String bn;
  final Color solid;
  final Color tint;
  final Color iconColor;
  final IconData icon;

  /// Unknown ids from old data or the SMS reader (people, salary...) become Other.
  static Category fromId(String id) =>
      Category.values.firstWhere((c) => c.name == id, orElse: () => Category.other);
}
