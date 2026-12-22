import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'dart:io';

/// Turns pictures of the report pages into one PDF.
/// The pages are drawn by Flutter (so Bangla joined letters are right) and placed in the PDF as images.
/// Nothing is sent anywhere: the file is made on the phone.

/// One PNG per page, in order. Each key must sit on a RepaintBoundary.
Future<List<Uint8List>> capturePages(List<GlobalKey> keys, {double pixelRatio = 3}) async {
  final out = <Uint8List>[];
  for (final k in keys) {
    final boundary = k.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    out.add(data!.buffer.asUint8List());
  }
  return out;
}

/// A4 PDF with one full-page picture per page.
Future<Uint8List> pdfFromPngs(List<Uint8List> pages) async {
  final doc = pw.Document(title: 'Takzo report', creator: 'Takzo');
  for (final png in pages) {
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
    ));
  }
  return doc.save();
}

/// Where a finished PDF goes. Tests replace this with a fake.
abstract class ReportOutput {
  /// Opens the phone's share sheet.
  Future<void> share(String fileName, Uint8List bytes);

  /// Saves into the Downloads folder. Returns where it went, e.g. "Downloads/Takzo/…pdf".
  Future<String> save(String fileName, Uint8List bytes);
}

class PhoneReportOutput implements ReportOutput {
  static const _channel = MethodChannel('takzo/files');

  @override
  Future<void> share(String fileName, Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'application/pdf')], subject: 'Takzo report'));
  }

  @override
  Future<String> save(String fileName, Uint8List bytes) async {
    final where = await _channel.invokeMethod<String>('saveToDownloads', {'name': fileName, 'bytes': bytes});
    return where ?? 'Downloads/Takzo/$fileName';
  }
}

final reportOutputProvider = Provider<ReportOutput>((ref) => PhoneReportOutput());
