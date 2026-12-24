import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Extracts text from an image using Google ML Kit (offline).
class OcrScanner {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final _banglaRecognizer = TextRecognizer(script: TextRecognitionScript.devanagiri);

  Future<String> scan(File image, {bool bangla = false}) async {
    final input = InputImage.fromFile(image);
    final result = await _recognizer.processImage(input);
    if (result.text.trim().isEmpty && bangla) {
      final fallback = await _banglaRecognizer.processImage(input);
      return fallback.text;
    }
    return result.text;
  }

  void dispose() {
    _recognizer.close();
    _banglaRecognizer.close();
  }
}
