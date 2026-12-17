import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../engine/presentation/engine_providers.dart';
import '../../placement/domain/placement.dart';
import '../../placement/presentation/placement_screen.dart';
import '../data/meb_mark_store.dart';
import '../domain/meb_form_engine.dart';
import '../domain/meb_form_models.dart';

final mebMarkStoreProvider = Provider<MebMarkStore>((ref) {
  return MebMarkStore(ref.watch(sharedPreferencesProvider));
});

/// Öğretmen bir işaret ya da tur kaydettiğinde artırılır.
final mebFormRefreshProvider =
    NotifierProvider<MebFormRefreshNotifier, int>(MebFormRefreshNotifier.new);

class MebFormRefreshNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Giriş değerlendirmesindeki aile gözlemleri → formdaki işaretler.
/// Formda olduğu gibi yalnızca "yapıyor" (yardımsız) "+" sayılır.
final mebFamilyMarksProvider =
    Provider.family<Map<String, MebManualMark>, String>((ref, studentId) {
  final answers = ref.watch(placementObservationsProvider(studentId));
  final date = PlacementRules.lastDate(
        ref.watch(activityAttemptRepositoryProvider).forStudent(studentId),
      ) ??
      DateTime.now();
  return {
    for (final e in answers.entries)
      e.key: MebManualMark(
        e.value == ObservationAnswer.does ? MebMark.plus : MebMark.minus,
        MebMarkSource.family,
        date,
        note: 'Aile gözlemi: ${e.value.label}',
      ),
  };
});

/// Formun tamamı için geçerli sonuçlar.
final mebFormResultsProvider =
    Provider.family<List<MebGoalResult>, String>((ref, studentId) {
  ref.watch(mebFormRefreshProvider);
  return MebFormEngine.evaluate(
    trials: ref.watch(trialsProvider(studentId)),
    teacher: ref.watch(mebMarkStoreProvider).teacherMarks(studentId),
    family: ref.watch(mebFamilyMarksProvider(studentId)),
  );
});

final mebRoundsProvider =
    Provider.family<List<MebRound>, String>((ref, studentId) {
  ref.watch(mebFormRefreshProvider);
  return ref.watch(mebMarkStoreProvider).rounds(studentId);
});
