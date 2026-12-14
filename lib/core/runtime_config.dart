import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'env.dart';
import 'runtime_config_io.dart' if (dart.library.html) 'runtime_config_stub.dart'
    as disk;

/// dart-define yoksa `config/gemini.json` veya ortam değişkeninden anahtar okur.
Future<void> loadRuntimeConfig() async {
  Map<String, dynamic>? map;
  try {
    final raw = await rootBundle.loadString('config/gemini.json');
    map = _asMap(jsonDecode(raw));
  } catch (_) {}

  if (map == null) {
    try {
      final raw = await disk.readGeminiJsonFromDisk();
      if (raw != null) map = _asMap(jsonDecode(raw));
    } catch (_) {}
  }

  if (map == null) {
    debugPrint('[Env] config/gemini.json bulunamadı');
    return;
  }

  final sbUrl = '${map['SUPABASE_URL'] ?? ''}'.trim();
  final sbKey = '${map['SUPABASE_ANON_KEY'] ?? ''}'.trim();
  if (Env.runtimeSupabaseUrl.isEmpty && sbUrl.isNotEmpty && !sbUrl.contains('BURAYA')) {
    Env.runtimeSupabaseUrl = sbUrl;
    debugPrint('[Env] Supabase URL yüklendi: $sbUrl');
  }
  if (Env.runtimeSupabaseAnonKey.isEmpty && sbKey.isNotEmpty && !sbKey.contains('BURAYA')) {
    Env.runtimeSupabaseAnonKey = sbKey;
    debugPrint('[Env] Supabase Anon Key yüklendi');
  }
}

Map<String, dynamic>? _asMap(Object? decoded) {
  if (decoded is Map<String, dynamic>) return decoded;
  if (decoded is Map) return Map<String, dynamic>.from(decoded);
  return null;
}
