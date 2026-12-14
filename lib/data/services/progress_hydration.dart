import 'package:shared_preferences/shared_preferences.dart';

import '../../features/analytics/data/activity_session_repository.dart';
import '../../features/education/data/activity_attempt_repository.dart';
import 'education_progress_sync.dart';

/// Buluttan çekilen etkinlik geçmişini yerel cache'e yazar.
Future<bool> hydrateLocalProgress({
  required SharedPreferences prefs,
  required EducationProgressSync sync,
}) async {
  final pulled = await sync.pullProgress();
  if (pulled.attempts.isEmpty && pulled.sessions.isEmpty) {
    await sync.flushQueue();
    return false;
  }
  await ActivityAttemptRepository(prefs).mergeAll(pulled.attempts);
  await ActivitySessionRepository(prefs).mergeAll(pulled.sessions);
  return true;
}
