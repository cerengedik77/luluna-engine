import 'package:flutter/foundation.dart';
import 'package:lottie/lottie.dart';

/// Sık kullanılan Lottie’leri önceden yükler (ilk “Tebrikler” gecikmesini keser).
abstract final class LulunaLottiePrefetch {
  static const success = 'assets/animation/Success.json';
  static const failed = 'assets/animation/failed.json';

  static Future<void> warmUp() async {
    try {
      await Future.wait([
        AssetLottie(success).load(),
        AssetLottie(failed).load(),
      ]);
    } catch (e, st) {
      debugPrint('Lottie prefetch atlandı: $e\n$st');
    }
  }
}
