import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The 8 pictures and 7 backgrounds from assets/icons/icons.json. 56 icons in all.
class IconPicture {
  const IconPicture(this.id, this.name, this.nameBn);
  final String id;
  final String name;
  final String nameBn;
  String get svg => 'assets/icons/$id.svg';
}

const iconPictures = [
  IconPicture('tiger', 'Tiger', 'বাঘ'),
  IconPicture('shapla', 'Shapla', 'শাপলা'),
  IconPicture('rickshaw', 'Rickshaw', 'রিকশা'),
  IconPicture('family', 'Family', 'পরিবার'),
  IconPicture('bank', 'Clay bank', 'মাটির ব্যাংক'),
  IconPicture('ilish', 'Ilish', 'ইলিশ'),
  IconPicture('doel', 'Doel', 'দোয়েল'),
  IconPicture('cng', 'CNG', 'সিএনজি'),
];

const iconBackgrounds = <String, Color>{
  'purple': Color(0xFF5B2BC9),
  'blue': Color(0xFF2447E8),
  'green': Color(0xFF0E7F5F),
  'pink': Color(0xFFD93A86),
  'sky': Color(0xFF8FD8F5),
  'mint': Color(0xFF7CF2B4),
  'black': Color(0xFF1B2033),
};

/// Every icon id, like "tiger_purple". Must match the aliases made by tool/make_icon_aliases.py.
final allIconIds = [for (final p in iconPictures) for (final b in iconBackgrounds.keys) '${p.id}_$b'];

(String, String) splitIconId(String id) {
  final i = id.lastIndexOf('_');
  return i < 0 ? ('tiger', 'purple') : (id.substring(0, i), id.substring(i + 1));
}

/// Talks to AppIcon.kt. Tests use a fake.
abstract class IconSwitcher {
  Future<void> setIcon(String id);

  /// False when the phone's home screen does not allow it.
  Future<bool> pinPhoto(Uint8List bytes);
}

class AndroidIconSwitcher implements IconSwitcher {
  static const _channel = MethodChannel('takzo/icon');

  @override
  Future<void> setIcon(String id) async {
    try {
      await _channel.invokeMethod('setIcon', {'id': id, 'all': allIconIds});
    } on MissingPluginException {
      // Not Android.
    }
  }

  @override
  Future<bool> pinPhoto(Uint8List bytes) async {
    try {
      return await _channel.invokeMethod<bool>('pinPhoto', {'bytes': bytes}) ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}

final iconSwitcherProvider = Provider<IconSwitcher>((ref) => AndroidIconSwitcher());
