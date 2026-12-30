import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

final canRead = Platform.isAndroid || Platform.isIOS;

/// Reads the photo on the phone itself. Nothing is uploaded.
Future<String> readPhoto(String path) async {
  final r = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    return (await r.processImage(InputImage.fromFilePath(path))).text;
  } finally {
    await r.close();
  }
}
