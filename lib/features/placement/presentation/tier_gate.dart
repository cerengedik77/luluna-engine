import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../domain/placement.dart';
import 'placement_screen.dart';

/// Bir beceride çocuğa açık olan en yüksek seviye (tüm modüllerde aynı kural).
///
/// - Başlangıç: giriş değerlendirmesinin ya da öğretmenin verdiği seviye;
///   hiçbiri yoksa Kolay.
/// - Bu seviyedeki son 10 denemenin en az 8'i doğruysa bir üst seviye açılır.
/// - Öğretmen "Beceri Seviyeleri" bölümünden istediği seviyeyi açabilir.
SkillTier openTierFor(WidgetRef ref, String skillKey) =>
    _openTier(ref.watch, skillKey);

/// [openTierFor]'un build dışında (initState, geri çağrılar) kullanılanı.
SkillTier openTierRead(WidgetRef ref, String skillKey) =>
    _openTier(ref.read, skillKey);

SkillTier _openTier(
  T Function<T>(ProviderListenable<T> provider) get,
  String skillKey,
) {
  final studentId = get(placementStudentIdProvider);
  final start =
      get(approvedSkillTiersProvider(studentId))[skillKey] ?? SkillTier.easy;
  final recent = [
    for (final a in get(activityAttemptRepositoryProvider)
        .forStudent(studentId)
        .reversed)
      if (SkillKeys.fromCategory(a.category) == skillKey &&
          a.difficulty == start.name &&
          !isPlacementAttempt(a))
        a,
  ].take(10).toList();
  final ok = recent.where((a) => a.correct).length;
  final up = recent.length >= 10 && ok >= 8;
  final index = (start.index + (up ? 1 : 0))
      .clamp(0, SkillTier.values.length - 1);
  return SkillTier.values[index];
}

/// Kilitli seviyeye dokununca gösterilen açıklama.
void showLockedTierMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Bu seviye kilitli. Önceki seviyede 10 sorunun 8\'i doğru olunca '
        'ya da öğretmen açınca açılır.',
      ),
    ),
  );
}
