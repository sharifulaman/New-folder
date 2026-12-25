import 'dart:developer' as dev;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database.dart';
import '../data/providers.dart';
import '../email/email_config.dart';
import 'backup.dart';

const _folderName = 'Takzo Backups';
const _mimeFolder = 'application/vnd.google-apps.folder';
const _scope = drive.DriveApi.driveFileScope;

class _AuthClient extends http.BaseClient {
  _AuthClient(this._getHeaders);
  final Future<Map<String, String>?> Function() _getHeaders;
  final _inner = http.Client();
  Map<String, String>? _cached;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest r) async {
    _cached ??= await _getHeaders();
    if (_cached == null) throw DriveBackupException('Not signed in to Google');
    r.headers.addAll(_cached!);
    final res = await _inner.send(r);
    if (res.statusCode == 401) {
      _cached = await _getHeaders();
      if (_cached == null) throw DriveBackupException('Session expired');
      final retry = http.Request(r.method, r.url)..headers.addAll(_cached!);
      return _inner.send(retry);
    }
    return res;
  }

  @override
  void close() => _inner.close();
}

class DriveBackupException implements Exception {
  const DriveBackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DriveBackupFile {
  const DriveBackupFile({required this.id, required this.name, required this.date});
  final String id;
  final String name;
  final DateTime date;
}

class DriveBackup {
  DriveBackup(this._db);
  final AppDatabase _db;
  static bool _initialised = false;

  Future<void> _init() async {
    if (_initialised) return;
    await GoogleSignIn.instance.initialize(serverClientId: kGoogleWebClientId);
    _initialised = true;
  }

  Future<Map<String, String>?> _headers({required bool interactive}) async {
    await _init();
    GoogleSignInAccount? user = await GoogleSignIn.instance.attemptLightweightAuthentication();
    if (user == null && interactive) {
      user = await GoogleSignIn.instance.authenticate(scopeHint: const [_scope]);
    }
    if (user == null) return null;
    try {
      return await user.authorizationClient.authorizationHeaders(const [_scope], promptIfNecessary: interactive);
    } catch (e) {
      dev.log('Drive auth failed: $e', name: 'DriveBackup');
      if (!interactive) return null;
      rethrow;
    }
  }

  drive.DriveApi _api(http.Client client) => drive.DriveApi(client);

  Future<String> _ensureFolder(drive.DriveApi api) async {
    final existing = await api.files.list(
      q: "name = '$_folderName' and mimeType = '$_mimeFolder' and trashed = false",
      spaces: 'drive',
      $fields: 'files(id)',
    );
    if (existing.files != null && existing.files!.isNotEmpty) {
      return existing.files!.first.id!;
    }
    final folder = drive.File()
      ..name = _folderName
      ..mimeType = _mimeFolder;
    final created = await api.files.create(folder);
    return created.id!;
  }

  Future<void> upload(String password) async {
    final client = _AuthClient(() => _headers(interactive: true));
    try {
      final api = _api(client);
      final folderId = await _ensureFolder(api);
      final prefs = await SharedPreferences.getInstance();
      final data = await exportAll(_db, prefs);
      final bytes = await lockBackup(data, password);
      final d = DateTime.now();
      final name = 'Takzo-${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}.takzo';

      // Remove older backup with the same name (one per day).
      final dup = await api.files.list(
        q: "name = '$name' and '$folderId' in parents and trashed = false",
        $fields: 'files(id)',
      );
      for (final f in dup.files ?? []) {
        await api.files.delete(f.id!);
      }

      final file = drive.File()
        ..name = name
        ..parents = [folderId];
      final media = drive.Media(Stream.value(bytes), bytes.length);
      await api.files.create(file, uploadMedia: media);
    } finally {
      client.close();
    }
  }

  Future<List<DriveBackupFile>> list() async {
    final client = _AuthClient(() => _headers(interactive: true));
    try {
      final api = _api(client);
      final folderId = await _ensureFolder(api);
      final res = await api.files.list(
        q: "'$folderId' in parents and trashed = false",
        orderBy: 'createdTime desc',
        $fields: 'files(id, name, createdTime)',
        pageSize: 30,
      );
      return (res.files ?? [])
          .where((f) => f.name?.endsWith('.takzo') == true)
          .map((f) => DriveBackupFile(
                id: f.id!,
                name: f.name!,
                date: f.createdTime ?? DateTime.now(),
              ))
          .toList();
    } finally {
      client.close();
    }
  }

  Future<Uint8List> download(String fileId) async {
    final client = _AuthClient(() => _headers(interactive: true));
    try {
      final api = _api(client);
      final media = await api.files.get(fileId, downloadOptions: drive.DownloadOptions.fullMedia) as drive.Media;
      final chunks = <List<int>>[];
      await for (final chunk in media.stream) {
        chunks.add(chunk);
      }
      return Uint8List.fromList(chunks.expand((c) => c).toList());
    } finally {
      client.close();
    }
  }

  /// Auto-backup: non-interactive, skips silently if not signed in.
  Future<bool> autoBackup() async {
    final headers = await _headers(interactive: false);
    if (headers == null) return false;
    final client = _AuthClient(() => Future.value(headers));
    try {
      final api = _api(client);
      final folderId = await _ensureFolder(api);
      final prefs = await SharedPreferences.getInstance();
      final password = prefs.getString('driveBackupPassword');
      if (password == null || password.isEmpty) return false;
      final data = await exportAll(_db, prefs);
      final bytes = await lockBackup(data, password);
      final d = DateTime.now();
      final name = 'Takzo-${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}.takzo';

      final dup = await api.files.list(
        q: "name = '$name' and '$folderId' in parents and trashed = false",
        $fields: 'files(id)',
      );
      for (final f in dup.files ?? []) {
        await api.files.delete(f.id!);
      }

      final file = drive.File()
        ..name = name
        ..parents = [folderId];
      final media = drive.Media(Stream.value(bytes), bytes.length);
      await api.files.create(file, uploadMedia: media);
      dev.log('Auto backup uploaded: $name', name: 'DriveBackup');
      return true;
    } catch (e) {
      dev.log('Auto backup failed: $e', name: 'DriveBackup');
      return false;
    } finally {
      client.close();
    }
  }
}

final driveBackupProvider = Provider((ref) => DriveBackup(ref.watch(databaseProvider)));
