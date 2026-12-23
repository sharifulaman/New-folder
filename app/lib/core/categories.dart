import 'package:flutter/material.dart';

/// The 8 spending categories.
enum Category {
  groceries('Groceries', 'বাজার', Icons.shopping_cart_outlined),
  food('Food', 'খাবার', Icons.restaurant_outlined),
  transport('Transport', 'যাতায়াত', Icons.two_wheeler_outlined),
  bills('Bills', 'বিল', Icons.receipt_long_outlined),
  shopping('Shopping', 'কেনাকাটা', Icons.shopping_bag_outlined),
  health('Health', 'স্বাস্থ্য', Icons.favorite_border),
  family('Family', 'পরিবার', Icons.group_outlined),
  other('Other', 'অন্যান্য', Icons.more_horiz);

  const Category(this.en, this.bn, this.icon);
  final String en;
  final String bn;
  final IconData icon;

  Color get solid => CategoryColours.solidOf(this);
  Color get tint => CategoryColours.tintOf(this);
  Color get iconColor => CategoryColours.iconColorOf(this);

  /// Unknown ids from old data or the SMS reader (people, salary...) become Other.
  static Category fromId(String id) =>
      Category.values.firstWhere((c) => c.name == id, orElse: () => Category.other);
}

/// Default and custom category colours. Call [applyCustom] at app start.
class CategoryColours {
  CategoryColours._();

  static const _defaults = <Color>[
    Color(0xFF1B6FBF), // groceries
    Color(0xFFC9500F), // food
    Color(0xFF0B7A5E), // transport
    Color(0xFF6B47D1), // bills
    Color(0xFFC42873), // shopping
    Color(0xFFA61B1B), // health
    Color(0xFF0B5F52), // family
    Color(0xFF3B4560), // other
  ];

  static const _defaultTints = <Color>[
    Color(0xFFE3F1FF),
    Color(0xFFFFE9DC),
    Color(0xFFFFF3C9),
    Color(0xFFECE7FF),
    Color(0xFFFFE3EE),
    Color(0xFFFFE3E3),
    Color(0xFFDDF5F0),
    Color(0xFFEDF0F7),
  ];

  static const _defaultIconColors = <Color>[
    Color(0xFF0B5394),
    Color(0xFFA33C06),
    Color(0xFF7A5600),
    Color(0xFF4B35A8),
    Color(0xFFA3195B),
    Color(0xFFA61B1B),
    Color(0xFF0B5F52),
    Color(0xFF3B4560),
  ];

  static List<Color>? _custom;

  static Color solidOf(Category c) => _custom?[c.index] ?? _defaults[c.index];

  static Color tintOf(Category c) {
    if (_custom == null) return _defaultTints[c.index];
    return Color.lerp(_custom![c.index], Colors.white, 0.85)!;
  }

  static Color iconColorOf(Category c) {
    if (_custom == null) return _defaultIconColors[c.index];
    return Color.lerp(_custom![c.index], Colors.black, 0.2)!;
  }

  static void applyCustom(String encoded) {
    if (encoded.isEmpty) {
      _custom = null;
      return;
    }
    final parts = encoded.split(',');
    if (parts.length != 8) {
      _custom = null;
      return;
    }
    _custom = parts.map((s) => Color(int.parse(s, radix: 16))).toList();
  }

  static String encode(List<Color> colors) =>
      colors.map((c) => c.value.toRadixString(16).padLeft(8, '0')).join(',');

  static List<Color> current() => [for (final c in Category.values) solidOf(c)];

  static List<Color> defaults() => List.unmodifiable(_defaults);
}
