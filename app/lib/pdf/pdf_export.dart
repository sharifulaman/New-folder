import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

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
