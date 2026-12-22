import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'update_config.dart';
import 'update_info.dart';

/// Big updates without the Play Store (section 13). Steps: check -> download -> check SHA-256 ->
/// back up the database -> Android checks the signing key -> install.
/// Only version.json and the APK are downloaded. Nothing about you or your money is sent.
class UpdateService {
  UpdateService({MethodChannel? channel, HttpClient Function()? http})
      : _c = channel ?? const MethodChannel('takzo/schedule'),
        _http = http ?? HttpClient.new;
  final MethodChannel _c;
  final HttpClient Function() _http;

  Future<int> currentBuild() async => (await _c.invokeMethod<int>('versionCode')) ?? 0;
  Future<String> currentVersion() async => (await _c.invokeMethod<String>('versionName')) ?? '';
  Future<bool> onWifi() async => (await _c.invokeMethod<bool>('isWifi')) ?? false;

  /// The newer version, or null when this phone is up to date.
  Future<UpdateInfo?> check() async {
    final client = _http()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(Uri.parse(kUpdateManifestUrl));
      final res = await req.close();
      if (res.statusCode != 200) return null;
      final info = UpdateInfo.parse(await res.transform(const SystemEncoding().decoder).join());
      return info.isNewerThan(await currentBuild()) ? info : null;
    } finally {
      client.close(force: true);
    }
  }

  Future<File> _file(UpdateInfo u) async {
    final dir = Directory('${(await getApplicationCacheDirectory()).path}/updates')..createSync(recursive: true);
    return File('${dir.path}/takzo-${u.build}.apk');
  }

  /// An already downloaded and checked APK, if there is one.
  Future<File?> ready(UpdateInfo u) async {
    final f = await _file(u);
    if (!f.existsSync()) return null;
    if (sameSha256(await f.readAsBytes(), u.sha256)) return f;
    f.deleteSync();
    return null;
  }

  /// Downloads the APK. [progress] gets 0 to 1. Throws [StateError] when the SHA-256 is wrong (the file is deleted).
  /// When [stop] turns true the half file is deleted and [UpdateStopped] is thrown.
  Future<File> download(UpdateInfo u, {void Function(double)? progress, bool Function()? stop}) async {
    final have = await ready(u);
    if (have != null) return have;
    final file = await _file(u);
    final client = _http()..connectionTimeout = const Duration(seconds: 20);
    try {
      final res = await (await client.getUrl(Uri.parse(u.url))).close();
      if (res.statusCode != 200) throw HttpException('Download failed (${res.statusCode})');
      final total = res.contentLength;
      var got = 0;
      final sink = file.openWrite();
      final hasher = AccumulatorSink<Digest>();
      final hash = sha256.startChunkedConversion(hasher);
      await for (final chunk in res) {
        if (stop?.call() ?? false) {
          await sink.close();
          if (file.existsSync()) file.deleteSync();
          throw const UpdateStopped();
        }
        sink.add(chunk);
        hash.add(chunk);
        got += chunk.length;
        if (total > 0) progress?.call(got / total);
      }
      await sink.close();
      hash.close();
      if (hasher.events.single.toString() != u.sha256) {
        file.deleteSync();
        throw StateError('The downloaded file is not the right one. It was deleted.');
      }
      return file;
    } finally {
      client.close(force: true);
    }
  }

  /// A copy of the (encrypted) database before installing, in app storage.
  Future<void> backupDatabase(int build) async {
    final dir = await getApplicationSupportDirectory();
    final db = File('${dir.path}/takzo.db');
    if (!db.existsSync()) return;
    final out = Directory('${dir.path}/before-update')..createSync(recursive: true);
    for (final suffix in ['', '-wal', '-shm']) {
      final f = File('${db.path}$suffix');
      if (f.existsSync()) f.copySync('${out.path}/takzo-before-$build.db$suffix');
    }
  }

  /// Null when Android is installing it. Otherwise why not: other_key, other_app, not_newer, not_an_app, no_permission.
  Future<String?> install(File apk, int build) async {
    if (!(await _c.invokeMethod<bool>('canInstall') ?? false)) {
      await _c.invokeMethod('openInstallSettings');
      return 'no_permission';
    }
    await backupDatabase(build);
    return _c.invokeMethod<String>('install', {'path': apk.path});
  }
}

/// The person tapped Stop.
class UpdateStopped implements Exception {
  const UpdateStopped();
}

/// Collects the result of a chunked hash.
class AccumulatorSink<T> implements Sink<T> {
  final events = <T>[];
  @override
  void add(T event) => events.add(event);
  @override
  void close() {}
}

final updateServiceProvider = Provider<UpdateService>((ref) => UpdateService());

/// The newer version, checked once per app start (null = up to date or no internet).
final availableUpdateProvider = FutureProvider<UpdateInfo?>((ref) async {
  try {
    return await ref.read(updateServiceProvider).check().timeout(const Duration(seconds: 20));
  } catch (_) {
    return null;
  }
});
