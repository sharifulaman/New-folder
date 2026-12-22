import 'dart:convert';

import 'package:crypto/crypto.dart';

/// version.json, as in section 13:
/// { "version": "1.2.0", "build": 12, "sizeMb": 18, "sha256": "…", "url": "https://…/takzo-1.2.0.apk",
///   "news": { "en": ["Full black mode"], "bn": ["পুরো কালো মোড"] } }
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.build,
    required this.sizeMb,
    required this.sha256,
    required this.url,
    this.newsEn = const [],
    this.newsBn = const [],
  });

  final String version;
  final int build;
  final num sizeMb;
  final String sha256;
  final String url;
  final List<String> newsEn;
  final List<String> newsBn;

  /// Throws [FormatException] when something important is missing or the address is not https.
  factory UpdateInfo.fromJson(Map<String, dynamic> j) {
    final url = j['url'] as String? ?? '';
    final sha = (j['sha256'] as String? ?? '').toLowerCase();
    if (!url.startsWith('https://')) throw const FormatException('The APK address must start with https://');
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(sha)) throw const FormatException('sha256 is missing or wrong');
    final news = (j['news'] as Map?)?.cast<String, dynamic>() ?? const {};
    return UpdateInfo(
      version: j['version'] as String,
      build: (j['build'] as num).toInt(),
      sizeMb: j['sizeMb'] as num? ?? 0,
      sha256: sha,
      url: url,
      newsEn: List<String>.from(news['en'] as List? ?? const []),
      newsBn: List<String>.from(news['bn'] as List? ?? const []),
    );
  }

  static UpdateInfo parse(String text) => UpdateInfo.fromJson(jsonDecode(text) as Map<String, dynamic>);

  bool isNewerThan(int currentBuild) => build > currentBuild;

  List<String> news(bool bangla) => bangla && newsBn.isNotEmpty ? newsBn : newsEn;
}

/// True when [bytes] are exactly the file version.json describes.
bool sameSha256(List<int> bytes, String expected) => sha256.convert(bytes).toString() == expected.toLowerCase();
