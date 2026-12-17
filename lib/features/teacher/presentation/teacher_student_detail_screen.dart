import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../data/models/family_linking.dart';
import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/models/student_profile.dart';
import '../../../data/providers.dart';
import '../../analytics/domain/analytics_models.dart';
import '../../analytics/domain/student_mistake_aggregator.dart';
import '../../analytics/presentation/analytics_providers.dart';
import '../../analytics/presentation/teacher_reports_screen.dart';
import '../../education/domain/level_suggestion.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../engine/presentation/teacher_engine_section.dart';
import '../../assignments/presentation/assignment_providers.dart';

/// Öğrenci / çocuk detay — performans + hatalar.
/// [forParent] true iken seviye onayı gizlenir (veli görünümü).
class TeacherStudentDetailScreen extends ConsumerWidget {
  const TeacherStudentDetailScreen({
    super.key,
    required this.studentId,
    this.forParent = false,
  });

  final String studentId;
  final bool forParent;

  static const _focusKeys = SkillKeys.mvp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = forParent
        ? null
        : ref.watch(teacherStudentsProvider);
    if (!forParent) ref.watch(teacherCloudRefreshProvider);
    final accessibility = ref.watch(educationAccessibilityProvider);
    final approved = forParent
        ? const <String, SkillTier>{}
        : ref.watch(approvedSkillTiersProvider(studentId));
    final suggestions = forParent
        ? const <LevelSuggestion>[]
        : ref.watch(levelSuggestionsProvider(studentId));
    final textTheme = Theme.of(context).textTheme;
    final reduce = accessibility.reducedDistractionMode;
    final homeRoute = forParent ? '/parent/reports' : '/teacher';

    String displayName;
    if (forParent) {
      final auth = ref.watch(authStateProvider);
      final educationId =
          ref.watch(currentStudentProfileProvider).asData?.value?.id;
      final allowed = FamilyLinking.parentWatches(
        attemptStudentId: studentId,
        parentAuthId: auth?.userId ?? '',
        parentEmail: auth?.email,
        educationStudentId: educationId,
      );
      if (!allowed || studentId.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) context.go('/parent');
        });
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      final raw = ref.watch(appStateProvider).profile?.name.trim();
      displayName =
          (raw != null && raw.isNotEmpty) ? raw : 'Çocuğum';
    } else {
      StudentProfile? student;
      final list = async?.asData?.value;
      if (list != null) {
        for (final s in list) {
          if (s.id == studentId) {
            student = s;
            break;
          }
        }
        student ??= list.isNotEmpty ? list.first : null;
      }
      displayName = student?.name ?? 'Öğrenci';
      if (student == null && async?.hasValue == true) {
        return EducationAccessibilityScope(
          textScale: accessibility.textScaleFactor,
          highContrast: accessibility.highContrast,
          child: Scaffold(
            body: LulunaAtmosphericBackground(
              studentHome: true,
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 40),
                  children: [
                    EducationHubHeader(
                      title: 'Öğrenci',
                      onBack: () => lulunaGoBack(
                        context,
                        fallbackLocation: homeRoute,
                      ),
                    ),
                    const SizedBox(height: 48),
                    const Center(child: Text('Öğrenci bulunamadı')),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    }

    final header = EducationHubHeader(
      title: displayName,
      onBack: () => lulunaGoBack(
        context,
        fallbackLocation: forParent ? '/parent' : homeRoute,
      ),
    );

    Widget body;
    if (!forParent && async != null) {
      body = async.when(
        loading: () => ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            header,
            const SizedBox(
              height: 240,
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
        error: (e, _) => ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            header,
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 0),
              child: Center(child: Text('$e')),
            ),
          ],
        ),
        data: (_) => _detailBody(
          context,
          ref,
          header: header,
          displayName: displayName,
          reduce: reduce,
          textTheme: textTheme,
          approved: approved,
          suggestions: suggestions,
        ),
      );
    } else {
      body = _detailBody(
        context,
        ref,
        header: header,
        displayName: displayName,
        reduce: reduce,
        textTheme: textTheme,
        approved: approved,
        suggestions: suggestions,
      );
    }

    return EducationAccessibilityScope(
      textScale: accessibility.textScaleFactor,
      highContrast: accessibility.highContrast,
      child: Scaffold(
        body: LulunaAtmosphericBackground(
          studentHome: true,
          child: SafeArea(child: body),
        ),
      ),
    );
  }

  Widget _detailBody(
    BuildContext context,
    WidgetRef ref, {
    required Widget header,
    required String displayName,
    required bool reduce,
    required TextTheme textTheme,
    required Map<String, SkillTier> approved,
    required List<LevelSuggestion> suggestions,
  }) {
    final analytics = ref.watch(studentAnalyticsProvider(studentId));
    final empty = analytics.attempts.isEmpty;
    final mistakeGroups = StudentMistakeAggregator.fromAttempts(
      analytics.attempts,
    );
    final wrongTotal = StudentMistakeAggregator.totalWrongAttempts(
      analytics.attempts,
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        header,
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
        if (!forParent) ...[
          EducationHeroArea(
            title: empty
                ? 'Henüz Deneme Yok'
                : '${(analytics.successRate * 100).toStringAsFixed(0)}% Başarı',
            subtitle: [
              if (!reduce)
                empty
                    ? 'Etkinlik tamamlandıkça burada görünür'
                    : '${analytics.attempts.length} Deneme',
              if (!reduce && wrongTotal > 0) '$wrongTotal Yanlış',
            ].where((e) => e.isNotEmpty).join(' · '),
            icon: Icons.insights_outlined,
            iconBackground: const Color(0xFFDDE1FF),
            iconColor: LulunaColors.primaryContainer,
          ),
          const SizedBox(height: 24),
        ],
        ..._sectionHeader(
          textTheme,
          title: 'Performans',
          subtitle: reduce ? null : 'Beceri bazlı doğru / yanlış özeti',
        ),
        _PerformanceSection(analytics: analytics),
        if (forParent) ...[
          const SizedBox(height: 10),
          _ParentReportActionCard(
            enabled: !empty,
            onTap: empty
                ? null
                : () => showLuLunaAnalyticsReportSheet(
                      context: context,
                      ref: ref,
                      studentId: studentId,
                      name: displayName,
                      analytics: analytics,
                      forParent: true,
                    ),
          ),
        ],
        const SizedBox(height: 24),
        ..._sectionHeader(
          textTheme,
          title: forParent ? 'Çocuğun Hataları' : 'Öğrencinin Hataları',
          subtitle: reduce
              ? null
              : wrongTotal == 0
                  ? 'Henüz kayıtlı yanlış deneme yok'
                  : '$wrongTotal yanlış deneme · ${mistakeGroups.length} soruda',
        ),
        _SoftPanel(
          child: _StudentMistakesPanel(
            groups: mistakeGroups,
            studentName: displayName,
          ),
        ),
        if (!forParent) ...[
          const SizedBox(height: 24),
          ..._sectionHeader(
            textTheme,
            title: 'Beceri Seviyeleri',
            subtitle: reduce
                ? null
                : 'Sistem önerir; sen onaylarsın. Öğrenci yalnızca onaylı seviyeyi görür.',
          ),
          for (final key in _focusKeys) ...[
            _SkillLevelCard(
              studentId: studentId,
              skillKey: key,
              approved: approved[key] ?? SkillTier.easy,
              suggestion: _suggestionFor(suggestions, key),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          TeacherEngineSection(
            studentId: studentId,
            studentName: displayName,
          ),
        ],
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _sectionHeader(
    TextTheme textTheme, {
    required String title,
    String? subtitle,
  }) {
    return [
      Text(
        title,
        style: textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: LulunaColors.onSurface,
        ),
      ),
      if (subtitle != null && subtitle.isNotEmpty) ...[
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(
            fontSize: 15,
            color: LulunaColors.onSurfaceVariant,
          ),
        ),
      ],
      const SizedBox(height: 8),
    ];
  }

  static LevelSuggestion? _suggestionFor(
    List<LevelSuggestion> list,
    String key,
  ) {
    for (final s in list) {
      if (s.skillKey == key) return s;
    }
    return null;
  }
}

class _PerformanceSection extends StatelessWidget {
  const _PerformanceSection({required this.analytics});

  final StudentAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final items = analytics.bySkillKey.isNotEmpty
        ? analytics.bySkillKey
        : analytics.byCategory;
    final correct =
        analytics.attempts.where((e) => e.correct).length;
    final wrong = analytics.attempts.length - correct;

    if (analytics.attempts.isEmpty) {
      return _SoftPanel(
        child: Text(
          'Öğrenci etkinlik çözdükçe beceri özeti burada görünür.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: LulunaColors.onSurfaceVariant,
              ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Doğru',
                value: '$correct',
                accent: EducationAccent.emerald,
                icon: Icons.check_circle_outline,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                label: 'Yanlış',
                value: '$wrong',
                accent: const EducationAccent(
                  background: Color(0xFFFFF1F2),
                  foreground: Color(0xFFBE123C),
                  chipBackground: Color(0xFFFFE4E6),
                ),
                icon: Icons.cancel_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                label: 'Deneme',
                value: '${analytics.attempts.length}',
                accent: EducationAccent.indigo,
                icon: Icons.touch_app_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _SkillPerformanceCard(
            perf: items[i],
            accent: EducationAccent.at(i),
          ),
        ],
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.accent,
    required this.icon,
  });

  final String label;
  final String value;
  final EducationAccent accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      decoration: BoxDecoration(
        color: accent.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.chipBackground),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: accent.foreground),
          const SizedBox(height: 10),
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: accent.foreground,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: accent.foreground.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkillPerformanceCard extends StatelessWidget {
  const _SkillPerformanceCard({
    required this.perf,
    required this.accent,
  });

  final CategoryPerformance perf;
  final EducationAccent accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rate = perf.successRate.clamp(0.0, 1.0);
    final pct = (rate * 100).round();
    final tone = pct >= 80
        ? EducationAccent.emerald
        : pct >= 50
            ? EducationAccent.amber
            : const EducationAccent(
                background: Color(0xFFFFF1F2),
                foreground: Color(0xFFBE123C),
                chipBackground: Color(0xFFFFE4E6),
              );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: LulunaRadius.cardBorder,
        border: Border.all(
          color: LulunaColors.outlineVariant.withValues(alpha: 0.35),
        ),
        boxShadow: LulunaShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.auto_graph_outlined,
                  size: 20,
                  color: accent.foreground,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  perf.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: LulunaColors.onSurface,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: tone.chipBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '%$pct',
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tone.foreground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 10,
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth;
                  final correctW =
                      perf.attempts == 0 ? 0.0 : w * (perf.correct / perf.attempts);
                  return Stack(
                    children: [
                      Container(width: w, color: const Color(0xFFF1F5F9)),
                      if (perf.correct > 0)
                        Container(
                          width: correctW,
                          color: const Color(0xFF34D399),
                        ),
                      if (perf.wrong > 0)
                        Positioned(
                          left: correctW,
                          child: Container(
                            width: w - correctW,
                            height: 10,
                            color: const Color(0xFFFDA4AF),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _MiniLegend(
                color: const Color(0xFF34D399),
                label: '${perf.correct} doğru',
              ),
              const SizedBox(width: 14),
              _MiniLegend(
                color: const Color(0xFFFDA4AF),
                label: '${perf.wrong} yanlış',
              ),
              const Spacer(),
              Text(
                '${perf.attempts} deneme',
                style: textTheme.bodySmall?.copyWith(
                  color: LulunaColors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniLegend extends StatelessWidget {
  const _MiniLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: LulunaColors.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _StudentMistakesPanel extends StatelessWidget {
  const _StudentMistakesPanel({
    required this.groups,
    required this.studentName,
  });

  final List<StudentMistakeGroup> groups;
  final String studentName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (groups.isEmpty) {
      return Text(
        'Öğrenci etkinlik çözdükçe yanlış denemeler burada toplanır.',
        style: textTheme.bodyMedium?.copyWith(
          color: LulunaColors.onSurfaceVariant,
        ),
      );
    }

    final preview = groups.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < preview.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _MistakeRow(group: preview[i]),
        ],
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => _openAll(context),
          icon: const Icon(Icons.list_alt_outlined, size: 20),
          label: Text(
            groups.length > 5
                ? 'Tüm Hataları Gör (${groups.length})'
                : 'Detaylı Liste',
          ),
        ),
      ],
    );
  }

  void _openAll(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final maxH = MediaQuery.sizeOf(ctx).height * 0.8;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: SizedBox(
              height: maxH,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Hatalar — $studentName',
                    style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hangi etkinlikte, kaç kez ve hangi cevaplar verildi.',
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          color: LulunaColors.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: groups.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _MistakeCard(
                        group: groups[i],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MistakeRow extends StatelessWidget {
  const _MistakeRow({required this.group});

  final StudentMistakeGroup group;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFFFE4E6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${group.wrongCount}',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFFBE123C),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                group.categoryLabel,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${group.wrongCount} kez yanlış'
                '${group.wrongAnswers.isEmpty ? '' : ' · ${group.wrongAnswers.take(2).join(', ')}'}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: LulunaColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MistakeCard extends StatelessWidget {
  const _MistakeCard({required this.group});

  final StudentMistakeGroup group;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final when = group.lastAttemptedAt;
    final whenLabel =
        '${when.day.toString().padLeft(2, '0')}.${when.month.toString().padLeft(2, '0')}.${when.year}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LulunaColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  group.categoryLabel,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${group.wrongCount} kez',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFBE123C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${group.skillLabel} · ${group.difficultyLabel} · Son: $whenLabel',
            style: textTheme.bodySmall?.copyWith(
              color: LulunaColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            group.questionDisplayLabel,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (group.wrongAnswers.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Verilen cevaplar: ${group.wrongAnswers.join(' · ')}',
              style: textTheme.bodyMedium?.copyWith(
                color: LulunaColors.onSurface,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ParentReportActionCard extends StatelessWidget {
  const _ParentReportActionCard({
    required this.enabled,
    this.onTap,
  });

  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const accent = EducationAccent.indigo;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: LulunaRadius.cardBorder,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              color: LulunaColors.surfaceContainerLowest,
              borderRadius: LulunaRadius.cardBorder,
              border: Border.all(
                color: LulunaColors.outlineVariant.withValues(alpha: 0.35),
              ),
              boxShadow: LulunaShadows.card,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.description_outlined,
                    size: 20,
                    color: accent.foreground,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rapor Al',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: LulunaColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        enabled
                            ? 'PDF özet oluştur ve paylaş'
                            : 'Önce etkinlik verisi gerekir',
                        style: textTheme.bodySmall?.copyWith(
                          color: LulunaColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: LulunaColors.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SoftPanel extends StatelessWidget {
  const _SoftPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: LulunaRadius.cardLargeBorder,
        border: Border.all(
          color: LulunaColors.outlineVariant.withValues(alpha: 0.3),
        ),
        boxShadow: LulunaShadows.hero,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: child,
      ),
    );
  }
}

class _SkillLevelCard extends ConsumerWidget {
  const _SkillLevelCard({
    required this.studentId,
    required this.skillKey,
    required this.approved,
    required this.suggestion,
  });

  final String studentId;
  final String skillKey;
  final SkillTier approved;
  final LevelSuggestion? suggestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final suggested = suggestion?.suggestedLevel ?? approved;
    final differs = suggestion?.differsFromCurrent == true;
    final reason = suggestion?.reason ?? '';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: LulunaColors.outlineVariant.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: LulunaColors.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const EducationModuleIcon(
                  icon: Icons.tune,
                  size: 44,
                  background: Color(0xFFD8E2FF),
                  foreground: LulunaColors.primaryContainer,
                  radius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    SkillKeys.label(skillKey),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                ),
                SkillTierChip(tier: approved),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Onaylı: ${approved.label}',
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: LulunaColors.onSurface,
              ),
            ),
            Text(
              differs
                  ? 'Önerilen: ${suggested.label}'
                  : 'Önerilen: Mevcut Seviye Uygun',
              style: textTheme.bodyMedium?.copyWith(
                color: differs
                    ? LulunaColors.button
                    : LulunaColors.onSurfaceVariant,
                fontWeight: differs ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            if (reason.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                reason,
                style: textTheme.bodySmall?.copyWith(
                  color: LulunaColors.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tier in SkillTier.values)
                  ChoiceChip(
                    label: Text(tier.label),
                    selected: approved == tier,
                    onSelected: (_) => _setLevel(ref, tier),
                  ),
                if (differs)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      textStyle:
                          Theme.of(context).textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                    ),
                    onPressed: () => _setLevel(ref, suggested),
                    child: Text('Öneriyi Onayla (${suggested.label})'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setLevel(WidgetRef ref, SkillTier tier) async {
    await ref.read(studentSkillLevelRepositoryProvider).setTeacherLevel(
          studentId: studentId,
          skillKey: skillKey,
          tier: tier,
        );
    try {
      await ref.read(educationRepositoryProvider).upsertSkillLevel(
            studentId: studentId,
            skillKey: skillKey,
            tier: tier,
          );
    } catch (_) {}
    ref.read(skillLevelRefreshProvider.notifier).bump();
  }
}
