import 'dart:io';
import 'dart:ui' as ui;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart'
    show PdfDocument, PdfImageExt, PdfPageBaseExtensions, pdfrxFlutterInitialize;

/// Turns a rate confirmation file into plain text, on the device.
abstract interface class DocumentReader {
  /// Text from a photo or scanned image.
  Future<String> readImage(String path);

  /// Text from a PDF. Uses the text layer when there is one and falls back to
  /// OCR of rendered pages for scanned PDFs.
  Future<String> readPdf(String path);
}

/// Reads documents with ML Kit's bundled on-device text recognizer and PDFium.
/// No image or text leaves the phone.
class DeviceDocumentReader implements DocumentReader {
  static const int _maxPages = 4;
  static const int _minTextLayerChars = 80;

  @override
  Future<String> readImage(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(path));
      return _ordered(result);
    } finally {
      await recognizer.close();
    }
  }

  /// ML Kit returns blocks roughly in reading order; sorting lines by their
  /// vertical position keeps label/value pairs from table rows together.
  String _ordered(RecognizedText result) {
    final lines = <({double top, double left, String text})>[];
    for (final block in result.blocks) {
      for (final line in block.lines) {
        lines.add((top: line.boundingBox.top, left: line.boundingBox.left, text: line.text));
      }
    }
    if (lines.isEmpty) return result.text;
    final heights = result.blocks.expand((b) => b.lines).map((l) => l.boundingBox.height).toList()
      ..sort();
    final rowTolerance = heights[heights.length ~/ 2] * 0.6;
    lines.sort((a, b) => a.top.compareTo(b.top));
    final rows = <List<({double top, double left, String text})>>[];
    for (final l in lines) {
      if (rows.isNotEmpty && (l.top - rows.last.first.top).abs() <= rowTolerance) {
        rows.last.add(l);
      } else {
        rows.add([l]);
      }
    }
    return rows
        .map((r) => (r..sort((a, b) => a.left.compareTo(b.left))).map((l) => l.text).join('  '))
        .join('\n');
  }

  @override
  Future<String> readPdf(String path) async {
    await pdfrxFlutterInitialize();
    final doc = await PdfDocument.openFile(path);
    try {
      final pages = doc.pages.take(_maxPages).toList();
      final buffer = StringBuffer();
      for (final page in pages) {
        final text = await page.loadStructuredText();
        buffer.writeln(text.fullText);
      }
      final layer = buffer.toString().trim();
      if (layer.replaceAll(RegExp(r'\s'), '').length >= _minTextLayerChars) {
        return layer;
      }
      // Scanned PDF: render each page and OCR it.
      final tmp = await getTemporaryDirectory();
      final out = StringBuffer();
      for (var i = 0; i < pages.length; i++) {
        final page = pages[i];
        const scale = 2.5; // ~180 dpi, enough for OCR.
        final rendered = await page.render(
          fullWidth: page.width * scale,
          fullHeight: page.height * scale,
          backgroundColor: 0xffffffff,
        );
        if (rendered == null) continue;
        final ui.Image image;
        try {
          image = await rendered.createImage();
        } finally {
          rendered.dispose();
        }
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (png == null) continue;
        final file = File(
          p.join(tmp.path, 'brokercut_page_${DateTime.now().microsecondsSinceEpoch}_$i.png'),
        );
        await file.writeAsBytes(png.buffer.asUint8List(), flush: true);
        try {
          out.writeln(await readImage(file.path));
        } finally {
          await file.delete().catchError((_) => file);
        }
      }
      return out.toString().trim();
    } finally {
      await doc.dispose();
    }
  }
}
