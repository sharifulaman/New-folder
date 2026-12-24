import 'package:drift/drift.dart';
import 'package:flutter/material.dart';

import '../core/categories.dart';
import 'database.dart';

/// Icons available for custom categories.
const kCategoryIcons = <String, IconData>{
  'label_outlined': Icons.label_outlined,
  'restaurant_outlined': Icons.restaurant_outlined,
  'local_cafe_outlined': Icons.local_cafe_outlined,
  'school_outlined': Icons.school_outlined,
  'pets_outlined': Icons.pets_outlined,
  'fitness_center_outlined': Icons.fitness_center_outlined,
  'music_note_outlined': Icons.music_note_outlined,
  'home_outlined': Icons.home_outlined,
  'work_outlined': Icons.work_outlined,
  'card_giftcard_outlined': Icons.card_giftcard_outlined,
  'phone_outlined': Icons.phone_outlined,
  'wifi_outlined': Icons.wifi_outlined,
  'directions_car_outlined': Icons.directions_car_outlined,
  'flight_outlined': Icons.flight_outlined,
  'child_care_outlined': Icons.child_care_outlined,
  'book_outlined': Icons.book_outlined,
  'brush_outlined': Icons.brush_outlined,
  'sports_esports_outlined': Icons.sports_esports_outlined,
  'savings_outlined': Icons.savings_outlined,
  'construction_outlined': Icons.construction_outlined,
};

IconData iconForName(String name) => kCategoryIcons[name] ?? Icons.label_outlined;

/// A category that can be either built-in or user-created.
class AnyCategory {
  const AnyCategory({
    required this.key,
    required this.name,
    required this.nameBn,
    required this.icon,
    required this.color,
    this.customId,
  });

  /// Built-in: enum name. Custom: "custom_<id>".
  final String key;
  final String name;
  final String nameBn;
  final IconData icon;
  final Color color;
  final int? customId;

  bool get isCustom => customId != null;

  String label(bool bangla) => bangla && nameBn.isNotEmpty ? nameBn : name;

  Color get tint => Color.lerp(color, Colors.white, 0.85)!;
  Color get iconColor => Color.lerp(color, Colors.black, 0.2)!;

  static List<AnyCategory> builtIn() => [
        for (final c in Category.values)
          AnyCategory(key: c.name, name: c.en, nameBn: c.bn, icon: c.icon, color: c.solid),
      ];
}

class CategoryRepository {
  CategoryRepository(this._db);
  final AppDatabase _db;

  Stream<List<CustomCategory>> watchAll() => _db.select(_db.customCategories).watch();

  Future<List<CustomCategory>> getAll() => _db.select(_db.customCategories).get();

  Future<int> add({required String name, String nameBn = '', String icon = 'label_outlined', required int color}) async {
    final count = await _db.customCategories.count().getSingle();
    return _db.into(_db.customCategories).insert(CustomCategoriesCompanion.insert(
      name: name,
      nameBn: Value(nameBn),
      icon: Value(icon),
      color: color,
      position: Value(count),
    ));
  }

  Future<void> update(int id, {String? name, String? nameBn, String? icon, int? color}) =>
      (_db.update(_db.customCategories)..where((t) => t.id.equals(id))).write(CustomCategoriesCompanion(
        name: name == null ? const Value.absent() : Value(name),
        nameBn: nameBn == null ? const Value.absent() : Value(nameBn),
        icon: icon == null ? const Value.absent() : Value(icon),
        color: color == null ? const Value.absent() : Value(color),
      ));

  Future<void> delete(int id) => (_db.delete(_db.customCategories)..where((t) => t.id.equals(id))).go();

  /// All categories: 8 built-in + user-created.
  Stream<List<AnyCategory>> watchAllCategories() =>
      watchAll().map((custom) => [
            ...AnyCategory.builtIn(),
            for (final c in custom)
              AnyCategory(
                key: 'custom_${c.id}',
                name: c.name,
                nameBn: c.nameBn,
                icon: iconForName(c.icon),
                color: Color(c.color),
                customId: c.id,
              ),
          ]);

  // --- Subcategories ---

  Stream<List<Subcategory>> watchSubcategories(String categoryKey) =>
      (_db.select(_db.subcategories)..where((t) => t.categoryKey.equals(categoryKey))..orderBy([(t) => OrderingTerm.desc(t.timesUsed)])).watch();

  Future<List<Subcategory>> getSubcategories(String categoryKey) =>
      (_db.select(_db.subcategories)..where((t) => t.categoryKey.equals(categoryKey))..orderBy([(t) => OrderingTerm.desc(t.timesUsed)])).get();

  Future<int> addSubcategory(String categoryKey, String name) =>
      _db.into(_db.subcategories).insert(SubcategoriesCompanion.insert(categoryKey: categoryKey, name: name));

  Future<void> bumpSubcategory(int id) async {
    final row = await (_db.select(_db.subcategories)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row != null) {
      await (_db.update(_db.subcategories)..where((t) => t.id.equals(id)))
          .write(SubcategoriesCompanion(timesUsed: Value(row.timesUsed + 1)));
    }
  }

  Future<void> deleteSubcategory(int id) => (_db.delete(_db.subcategories)..where((t) => t.id.equals(id))).go();
}
