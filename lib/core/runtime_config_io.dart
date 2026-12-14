import 'dart:convert';
import 'dart:io';

Future<String?> readGeminiJsonFromDisk() async {
  final fromEnv = Platform.environment['GEMINI_API_KEY']?.trim() ?? '';
  if (fromEnv.isNotEmpty) {
    return jsonEncode({'GEMINI_API_KEY': fromEnv});
  }
  final file = File('config/gemini.json');
  if (await file.exists()) return file.readAsString();
  return null;
}
