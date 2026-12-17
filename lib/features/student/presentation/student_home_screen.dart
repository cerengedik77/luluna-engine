import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/app_features.dart';
import '../../../data/providers.dart';
import '../../account/presentation/profile_screen.dart';
import '../../analytics/presentation/analytics_providers.dart';
import '../../assignments/presentation/assignment_providers.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../family/presentation/family_pin_sheet.dart';
import '../../family/presentation/family_session_providers.dart';
import '../../placement/presentation/placement_screen.dart';
import 'student_modules_grid.dart';
import '../../../data/models/family_linking.dart';

/// Öğrenci ana ekranı — ödevler + öğrenme modülleri.
class StudentHomeScreen extends ConsumerWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final app = ref.watch(appStateProvider);
    ref.watch(homeworkCloudPullProvider);
    final accessibility = ref.watch(educationAccessibilityProvider);
    final profileAsync = ref.watch(currentStudentProfileProvider);
    final openHomework = ref.watch(studentOpenAssignmentsProvider);
    final textTheme = Theme.of(context).textTheme;
    final childMode = ref.watch(isFamilyChildModeProvider);
    final childName = app.profile?.name.trim();
    final name = childMode && childName != null && childName.isNotEmpty
        ? childName
        : auth?.displayName?.trim().isNotEmpty == true
            ? auth!.displayName!.trim()
            : profileAsync.asData?.value?.name;
    final reduce = accessibility.reducedDistractionMode;
    final progress = _todayProgress(ref);
    final storeHome = !AppFeatures.enableTeacher;

    return EducationAccessibilityScope(
      textScale: accessibility.textScaleFactor,
      highContrast: accessibility.highContrast,
      child: Scaffold(
        body: LulunaAtmosphericBackground(
          studentHome: true,
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Günlük Program',
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                          color: LulunaColors.onSurface,
                        ),
                      ),
                    ),
                    childMode
                        ? IconButton(
                            tooltip: 'Veli',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            onPressed: () => requestParentMode(ref, context),
                            icon: const Icon(
                              Icons.lock_outline_rounded,
                              color: LulunaColors.onSurfaceVariant,
                            ),
                          )
                        : const HomeProfileButton(),
                  ],
                ),
                const SizedBox(height: 16),
                const OfflineStatusBanner(),
                Text(
                  name == null || name.isEmpty
                      ? 'Merhaba'
                      : 'Merhaba, $name',
                  style: textTheme.headlineSmall?.copyWith(
                    fontSize: 26,
                    height: 34 / 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.26,
                    color: LulunaColors.onSurface,
                  ),
                ),
                if (!reduce) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Hadi, bugün ne yapmak istersin?',
                    style: textTheme.bodyLarge?.copyWith(
                      fontSize: 16,
                      height: 26 / 16,
                      color: LulunaColors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _TodayProgressStrip(
                  activityCount: progress.count,
                  reduce: reduce,
                ),
                const SizedBox(height: 16),
                ..._placementSection(context, ref),
                const SizedBox(height: 22),
                ..._learnSection(
                  context,
                  textTheme: textTheme,
                  reduce: reduce,
                  embedModules: storeHome,
                ),
                if (AppFeatures.enableTeacher) ...[
                  const SizedBox(height: 24),
                  ..._homeworkSection(
                    context,
                    textTheme: textTheme,
                    reduce: reduce,
                    openCount: openHomework.length,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Giriş değerlendirmesi: yapılmadıysa öne çıkar, yapıldıysa yenileme bağlantısı.
  List<Widget> _placementSection(BuildContext context, WidgetRef ref) {
    final studentId = ref.watch(placementStudentIdProvider);
    final done = ref.watch(placementResultsProvider(studentId)).isNotEmpty;
    if (done) {
      return [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.push('/student/placement'),
            icon: const Icon(Icons.fact_check_outlined, size: 18),
            label: const Text('Giriş değerlendirmesini yenile (yetişkinle)'),
          ),
        ),
      ];
    }
    return [
      EducationHeroArea(
        title: 'Giriş Değerlendirmesi',
        subtitle: 'Yetişkinle birlikte, 10-15 dakika. Her alanda '
            'nereden başlanacağını belirler.',
        icon: Icons.fact_check_outlined,
        iconBackground: const Color(0xFFFFF7ED),
        iconColor: const Color(0xFFEA580C),
        onTap: () => context.push('/student/placement'),
      ),
    ];
  }

  /// Bugün tamamlanan etkinlik sayısı (oturum + kategori proxy).
  ({int count}) _todayProgress(WidgetRef ref) {
    ref.watch(analyticsRefreshProvider);
    ref.watch(skillLevelRefreshProvider);
    final authId = FamilyLinking.childIdFor(ref.watch(authStateProvider)?.userId, fallback: '');
    final profileId =
        ref.watch(currentStudentProfileProvider).asData?.value?.id ?? '';
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);

    bool isMine(String id) {
      if (id.isEmpty) return false;
      if (id == authId || id == profileId) return true;
      if (authId.isNotEmpty && id.startsWith('demo-student')) return true;
      if (profileId.startsWith('demo-student') &&
          authId.isNotEmpty &&
          id == authId) {
        return true;
      }
      return false;
    }

    final sessions = ref.watch(activitySessionRepositoryProvider).loadAll();
    final sessionCount = sessions.where((s) {
      if (!isMine(s.studentId)) return false;
      return !s.finishedAt.isBefore(dayStart);
    }).length;

    final attempts =
        ref.watch(activityAttemptRepositoryProvider).loadAll();
    final categories = <String>{};
    for (final a in attempts) {
      if (!isMine(a.studentId)) continue;
      if (a.attemptedAt.isBefore(dayStart)) continue;
      categories.add('${a.skill}|${a.category}');
    }

    final count =
        sessionCount >= categories.length ? sessionCount : categories.length;
    return (count: count);
  }

  List<Widget> _homeworkSection(
    BuildContext context, {
    required TextTheme textTheme,
    required bool reduce,
    required int openCount,
  }) {
    final subtitle = openCount == 0
        ? 'Şu an bekleyen bir ödevin yok, harikasın!'
        : openCount == 1
            ? 'Şu an senin için 1 ödev var, hadi başlayalım!'
            : 'Şu an senin için $openCount ödev var, hadi başlayalım!';
    return [
      Text(
        'Ödevler',
        style: textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: LulunaColors.onSurface,
        ),
      ),
      const SizedBox(height: 8),
      EducationHeroArea(
        title: 'Ödevlerim',
        subtitle: subtitle,
        icon: Icons.assignment_outlined,
        iconBackground: openCount > 0
            ? const Color(0xFFFFF7ED)
            : const Color(0xFFD8E2FF),
        iconColor: openCount > 0
            ? const Color(0xFFEA580C)
            : LulunaColors.button,
        onTap: () => context.push('/student/homework'),
      ),
    ];
  }

  List<Widget> _learnSection(
    BuildContext context, {
    required TextTheme textTheme,
    required bool reduce,
    required bool embedModules,
  }) {
    if (embedModules) {
      return [
        Text(
          'Etkinlikler',
          style: textTheme.titleMedium?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: LulunaColors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        const StudentModulesGrid(bottomSpacing: 0),
      ];
    }
    return [
      Text(
        'Etkinlikler',
        style: textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: LulunaColors.onSurface,
        ),
      ),
      const SizedBox(height: 8),
      EducationHeroArea(
        title: 'Öğrenme',
        subtitle:
            'Harika gidiyorsun! Yeni oyunlar keşfetmeye ve öğrenmeye başla.',
        icon: Icons.school_outlined,
        iconBackground: const Color(0xFFE0F2FE),
        iconColor: const Color(0xFF0284C7),
        onTap: () => context.push('/student/learn'),
      ),
    ];
  }
}

/// Bugünkü ilerleme — Çocuğa başarma hissi veren altın yıldızlar, sevimli rozet ve renkli ilerleme.
class _TodayProgressStrip extends StatelessWidget {
  const _TodayProgressStrip({
    required this.activityCount,
    required this.reduce,
  });

  final int activityCount;
  final bool reduce;

  int get _stars => activityCount.clamp(0, 3);

  String get _headline {
    if (activityCount <= 0) return 'İlk Yıldızını Kazan';
    if (activityCount == 1) return '1. Yıldız Cepte ⭐';
    if (activityCount == 2) return '2. Yıldız Cepte ⭐⭐';
    return 'Tebrikler Şampiyon! 🌟';
  }

  String get _support {
    if (activityCount <= 0) return 'Bir oyun seçip başla';
    if (activityCount == 1) return 'Harika, devam et';
    if (activityCount == 2) return 'Son 1 yıldız kaldı';
    return 'Tüm yıldızlar senin';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final stars = _stars;
    final support = _support;
    final allComplete = activityCount >= 3;

    return Semantics(
      label: '$_headline. $support',
      child: LulunaBouncyTap(
        onTap: () {},
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: LulunaRadius.cardBorder,
            border: Border.all(
              color: stars > 0
                  ? const Color(0xFFFDE68A)
                  : LulunaColors.outlineVariant.withValues(alpha: 0.4),
              width: 1.2,
            ),
            boxShadow: LulunaShadows.card,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Altın Yıldız Kapsülü
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: allComplete
                          ? const [Color(0xFFFEF3C7), Color(0xFFFDE68A)]
                          : const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFDE68A),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        if (i > 0) const SizedBox(width: 3),
                        Icon(
                          i < stars
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 26,
                          color: i < stars
                              ? const Color(0xFFFFB800)
                              : const Color(0xFFCBD5E1),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                // Metin ve Mini İlerleme Barı
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _headline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: LulunaColors.onSurface,
                          height: 1.2,
                        ),
                      ),
                      if (!reduce && support.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          support,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            color: LulunaColors.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                            height: 1.2,
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                      // Mini renkli bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (stars / 3.0).clamp(0.0, 1.0),
                          minHeight: 5,
                          backgroundColor: const Color(0xFFE2E8F0),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            allComplete
                                ? const Color(0xFFFFB800)
                                : LulunaColors.button,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
