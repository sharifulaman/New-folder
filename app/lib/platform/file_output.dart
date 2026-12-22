import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Saving, sharing and opening files. Everything stays on the phone unless the user shares it.
/// Tests replace this with a fake.
abstract class FileOutput {
  /// Saves into Downloads/Takzo. Returns where it went.
  Future<String> save(String fileName, Uint8List bytes, {String mime = 'application/pdf'});

  /// Opens the phone's share sheet.
  Future<void> share(String fileName, Uint8List bytes, {String mime = 'application/pdf'});

  /// Lets the user pick a file. Null when cancelled.
  Future<Uint8List?> pick();
}

class PhoneFileOutput implements FileOutput {
  static const _channel = MethodChannel('takzo/files');

  @override
  Future<String> save(String fileName, Uint8List bytes, {String mime = 'application/pdf'}) async {
    final where = await _channel.invokeMethod<String>('saveToDownloads', {'name': fileName, 'bytes': bytes, 'mime': mime});
    return where ?? 'Downloads/Takzo/$fileName';
  }

  @override
  Future<void> share(String fileName, Uint8List bytes, {String mime = 'application/pdf'}) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: mime)], subject: fileName));
  }

  @override
  Future<Uint8List?> pick() async {
    final f = await FilePicker.pickFile();
    return f == null ? null : await f.readAsBytes();
  }
}

final fileOutputProvider = Provider<FileOutput>((ref) => PhoneFileOutput());
