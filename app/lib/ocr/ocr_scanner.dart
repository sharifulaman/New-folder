import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Extracts text from an image using Google ML Kit (offline). Latin script: English words and digits.
class OcrScanner {
  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<String> scan(File image, {bool bangla = false}) async {
    final result = await _recognizer.processImage(InputImage.fromFile(image));
    return result.text;
  }

  void dispose() => _recognizer.close();
}
