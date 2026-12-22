import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../core/categories.dart';

/// Round-cornered tile with the category icon. Same colours in every theme.
class CategoryIconTile extends StatelessWidget {
  const CategoryIconTile(this.category, {super.key, this.size = kIconTile});
  final Category category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.tint,
        borderRadius: BorderRadius.circular(kRadiusIconTile),
      ),
      child: Icon(category.icon, size: size * 0.5, color: category.iconColor),
    );
  }
}
