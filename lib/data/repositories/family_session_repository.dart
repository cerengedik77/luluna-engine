import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Aile oturumunda görünen yüzey. Hesap velinindir; çocuk ayrı login değildir.
enum FamilySurface { parent, child }

/// Veli kodu (PIN) ve son açık yüzey — kullanıcıya göre yerelde saklanır.
class FamilySessionRepository {
  FamilySessionRepository(this._prefs, {this.userId});

  final SharedPreferences _prefs;
  final String? userId;

  static const _pinKey = 'family_pin_hash_v1';
  static const _surfaceKey = 'family_surface_v1';
  static const pinLength = 4;

  String _k(String base) => userId == null ? base : '${base}_$userId';

  static String normalizePin(String raw) =>
      raw.replaceAll(RegExp(r'[^0-9]'), '');

  static bool isValidPin(String pin) =>
      pin.length == pinLength && RegExp(r'^\d{4}$').hasMatch(pin);

  static String hashPin(String pin, {required String salt}) {
    final bytes = utf8.encode('luluna-family-pin|$salt|$pin');
    return sha256.convert(bytes).toString();
  }

  String get _salt => (userId == null || userId!.isEmpty) ? 'local' : userId!;

  String? loadPinHash() => _prefs.getString(_k(_pinKey));

  bool get hasPin {
    final hash = loadPinHash();
    return hash != null && hash.isNotEmpty;
  }

  bool verifyPin(String pin) {
    if (!isValidPin(pin) || !hasPin) return false;
    return loadPinHash() == hashPin(pin, salt: _salt);
  }

  Future<void> savePin(String pin) async {
    if (!isValidPin(pin)) {
      throw ArgumentError('PIN $pinLength haneli olmalıdır');
    }
    await _prefs.setString(_k(_pinKey), hashPin(pin, salt: _salt));
  }

  Future<void> clearPin() => _prefs.remove(_k(_pinKey));

  FamilySurface loadSurface() {
    final raw = _prefs.getString(_k(_surfaceKey));
    if (raw == FamilySurface.child.name) return FamilySurface.child;
    return FamilySurface.parent;
  }

  Future<void> saveSurface(FamilySurface surface) =>
      _prefs.setString(_k(_surfaceKey), surface.name);
}
