import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/family_linking.dart';
import '../../../data/providers.dart';

/// Velinin kayıtlı çocuklarından biri. İlk çocuğun anahtarı boştur (eski
/// kayıtlarla uyumlu); sonrakiler `c<zaman>` anahtarı alır.
class ChildEntry {
  const ChildEntry(this.key, this.name);
  final String key;
  final String name;

  Map<String, dynamic> toJson() => {'key': key, 'name': name};
  static ChildEntry fromJson(Map<String, dynamic> j) =>
      ChildEntry(j['key'] as String? ?? '', j['name'] as String? ?? '');
}

/// Bir veli hesabındaki çocuk listesi ve seçili çocuk (bu cihaz).
class ChildRegistry {
  ChildRegistry(this._prefs, this._uid);
  final SharedPreferences _prefs;
  final String _uid;

  String get _listKey => 'children_v1_$_uid';
  String get _activeKey => 'active_child_v1_$_uid';

  List<ChildEntry> list({String firstChildName = ''}) {
    final raw = _prefs.getString(_listKey);
    if (raw == null) {
      return [ChildEntry('', firstChildName)];
    }
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          ChildEntry.fromJson(Map<String, dynamic>.from(e as Map)),
      ];
    } catch (_) {
      return [ChildEntry('', firstChildName)];
    }
  }

  String get activeKey => _prefs.getString(_activeKey) ?? '';

  Future<void> _save(List<ChildEntry> l) =>
      _prefs.setString(_listKey, jsonEncode([for (final e in l) e.toJson()]));

  /// Yeni çocuk ekler ve anahtarını döner.
  Future<String> add(String name, {String firstChildName = ''}) async {
    final key = 'c${DateTime.now().millisecondsSinceEpoch}';
    await _save([...list(firstChildName: firstChildName), ChildEntry(key, name)]);
    return key;
  }

  Future<void> rename(String key, String name,
      {String firstChildName = ''}) async {
    await _save([
      for (final e in list(firstChildName: firstChildName))
        e.key == key ? ChildEntry(key, name) : e,
    ]);
  }

  Future<void> setActive(String key) => _prefs.setString(_activeKey, key);
}

final childRegistryProvider = Provider<ChildRegistry>((ref) {
  final uid = ref.watch(authStateProvider.select((s) => s?.userId)) ?? '';
  return ChildRegistry(ref.watch(sharedPreferencesProvider), uid);
});
