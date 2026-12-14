import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/providers.dart';
import 'feedback_model.dart';

final feedbackRepositoryProvider = Provider<FeedbackRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return FeedbackRepository(prefs);
});

class FeedbackRepository {
  FeedbackRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _feedbackListKey = 'luluna_user_feedbacks';
  static const _lastFeedbackTimeKey = 'luluna_last_feedback_timestamp';
  static const contactEmail = 'iletisim.luluna@gmail.com';
  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.luluna.app';

  /// Geri bildirimi yerel belleğe kaydeder.
  Future<void> saveFeedback(AppFeedback feedback) async {
    try {
      final list = _prefs.getStringList(_feedbackListKey) ?? [];
      list.add(feedback.toJson());
      await _prefs.setStringList(_feedbackListKey, list);
      await _prefs.setString(
        _lastFeedbackTimeKey,
        DateTime.now().toIso8601String(),
      );
    } catch (e) {
      debugPrint('Feedback save error: $e');
    }
  }

  /// Kayıtlı geri bildirimleri getirir.
  List<AppFeedback> getFeedbacks() {
    final list = _prefs.getStringList(_feedbackListKey) ?? [];
    return list.map(AppFeedback.fromJson).toList();
  }

  /// Google Play Store değerlendirme sayfasını açar.
  Future<bool> openPlayStore() async {
    final uri = Uri.parse(playStoreUrl);
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Play store open error: $e');
    }
    return false;
  }

  /// Doğrudan e-posta istemcisini açar.
  Future<bool> sendEmail({
    required String subject,
    required String body,
  }) async {
    final emailUri = Uri(
      scheme: 'mailto',
      path: contactEmail,
      queryParameters: {
        'subject': subject,
        'body': body,
      },
    );
    try {
      if (await canLaunchUrl(emailUri)) {
        return await launchUrl(emailUri);
      }
    } catch (e) {
      debugPrint('Email launch error: $e');
    }
    return false;
  }
}
