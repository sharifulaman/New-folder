import 'package:flutter/material.dart';

/// What the user wants to buy. Picks the icon on the New goal page.
enum GoalType {
  gadget('Gadget', Icons.headphones_outlined),
  clothes('Clothes', Icons.shopping_bag_outlined),
  family('Family', Icons.group_outlined),
  other('Other', Icons.flag_outlined);

  const GoalType(this.label, this.icon);
  final String label;
  final IconData icon;

  static GoalType fromId(String id) => values.firstWhere((t) => t.name == id, orElse: () => other);
}
