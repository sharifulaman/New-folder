import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../platform/app_icon_switcher.dart';

/// An app icon picture on its background, with rounded corners, like on the home screen.
class AppIconTile extends StatelessWidget {
  const AppIconTile({super.key, required this.picture, required this.background, this.size = 60});
  final String picture;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * 0.24)),
        clipBehavior: Clip.antiAlias,
        child: SvgPicture.asset('assets/icons/$picture.svg', fit: BoxFit.cover),
      );

  /// From an id like "tiger_purple".
  factory AppIconTile.of(String id, {Key? key, double size = 60}) {
    final (p, b) = splitIconId(id);
    return AppIconTile(key: key, picture: p, background: iconBackgrounds[b] ?? iconBackgrounds['purple']!, size: size);
  }
}
