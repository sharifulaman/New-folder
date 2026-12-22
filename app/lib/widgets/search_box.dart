import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../app/tokens.dart';

/// Search field with a magnifier.
class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
      child: TextField(
        onChanged: onChanged,
        style: TextStyle(fontFamily: kFontFamily, fontSize: TextSizes.body, color: c.text),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontFamily: kFontFamily, fontSize: TextSizes.body, color: c.subText),
          prefixIcon: Icon(Icons.search, color: c.subText),
          filled: true,
          fillColor: c.control,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(kRadiusControl), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}
