import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../data/providers.dart';
import '../../analytics/domain/analytics_service.dart';
import '../../assignments/domain/assignment_models.dart';
import '../../assignments/domain/homework_catalog.dart';
import '../../assignments/presentation/assignment_providers.dart';
import '../data/student_modules.dart';

/// Çocuk ödev listesi — ana sayfa kartlarından farklı, sakin liste düzeni.
class StudentHomeworkScreen extends ConsumerWidget {
  const StudentHomeworkScreen({super.key});

  static String? routeFor(HomeworkAssignment a) {
    if (a.hasCustomQuestions) return '/student/homework/custom/${a.id}';
    return HomeworkCatalog.studentRoute(
      skill: a.skill,
      category: a.category,
      difficulty: a.difficulty,
      questionCount: a.questionCount,
      assignmentId: a.id,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accessibility = ref.watch(educationAccessibilityProvider);
    final openHomework = ref.watch(studentOpenAssignmentsProvider);
    // Öğretmenin başka cihazdan verdiği ödevleri ve durumları al.
    ref.watch(homeworkCloudPullProvider);
    final openIds = {for (final a in openHomework) a.id};
    final since = DateTime.now().subtract(const Duration(days: 14));
    final completedHomework = [
      for (final a in ref.watch(studentAssignmentsProvider))
        if (!openIds.contains(a.id) && a.createdAt.isAfter(since)) a,
    ];
    final reduce = accessibility.reducedDistractionMode;

    return EducationAccessibilityScope(
      textScale: accessibility.textScaleFactor,
      highContrast: accessibility.highContrast,
      child: Scaffold(
        body: LulunaAtmosphericBackground(
          studentHome: true,
          child: SafeArea(
            child: openHomework.isEmpty
                ? ListView(
                    padding: const EdgeInsets.only(bottom: 40),
                    children: [
                      EducationHubHeader(
                        title: 'Ödevler',
                        onBack: () => lulunaGoBack(
                          context,
                          fallbackLocation: '/student',
                        ),
                      ),
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height * 0.55,
                        child: _EmptyHomework(reduce: reduce),
                      ),
                      if (completedHomework.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                          child: _CompletedList(items: completedHomework),
                        ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 40),
                    children: [
                      EducationHubHeader(
                        title: 'Ödevler',
                        onBack: () => lulunaGoBack(
                          context,
                          fallbackLocation: '/student',
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: _HomeworkList(
                          items: openHomework,
                          reduce: reduce,
                        ),
                      ),
                      if (completedHomework.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                          child: _CompletedList(items: completedHomework),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Son iki haftada bitirilen ödevler: çocuk yaptığını görsün.
class _CompletedList extends StatelessWidget {
  const _CompletedList({required this.items});

  final List<HomeworkAssignment> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tamamladıkların',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: LulunaColors.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        for (final a in items) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE7F6EC),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF1B7F3B),
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    a.title,
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                ),
                Text(
                  'Tamamlandı',
                  style: textTheme.labelLarge?.copyWith(
                    color: const Color(0xFF1B7F3B),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _EmptyHomework extends StatelessWidget {
  const _EmptyHomework({required this.reduce});

  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Kısa ekranlarda (yatay telefon, küçük tablet penceresi) taşmasın.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 16, 32, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const EducationModuleIcon(
              icon: Icons.assignment_outlined,
              size: 96,
              background: Color(0xFFD8E2FF),
              foreground: LulunaColors.primaryContainer,
              radius: 24,
            ),
            const SizedBox(height: 28),
            Text(
              'Bugün ödevin yok',
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: LulunaColors.onSurface,
              ),
            ),
            if (!reduce) ...[
              const SizedBox(height: 10),
              Text(
                'Öğretmenin sana ödev gönderirse burada görünür.',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  height: 1.45,
                  color: LulunaColors.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 28),
            TextButton(
              onPressed: () => context.go('/student/learn'),
              style: TextButton.styleFrom(
                foregroundColor: LulunaColors.primaryContainer,
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              child: const Text('Öğrenmeye git →'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeworkList extends StatelessWidget {
  const _HomeworkList({
    required this.items,
    required this.reduce,
  });

  final List<HomeworkAssignment> items;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!reduce) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: const Color(0xFFE8EEFF).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 22,
                    color: LulunaColors.primaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items.length == 1
                        ? '1 ödevin var — hadi başlayalım!'
                        : '${items.length} ödevin var — hadi bak bakalım!',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        for (var i = 0; i < items.length; i++) ...[
          _HomeworkRow(
            index: i + 1,
            assignment: items[i],
            reduce: reduce,
            onTap: () {
              final route = StudentHomeworkScreen.routeFor(items[i]);
              if (route == null) return;
              ActiveHomework.open(items[i].id);
              context.push(route);
            },
          ),
          if (i != items.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _HomeworkRow extends StatelessWidget {
  const _HomeworkRow({
    required this.index,
    required this.assignment,
    required this.reduce,
    required this.onTap,
  });

  final int index;
  final HomeworkAssignment assignment;
  final bool reduce;
  final VoidCallback onTap;

  (IconData, Color, Color) get _style {
    for (final m in StudentModules.all) {
      if (m.skill == assignment.skill) {
        return (m.icon, m.iconBackground, m.iconColor);
      }
    }
    return (
      Icons.assignment_rounded,
      const Color(0xFFEEF2FF),
      const Color(0xFF4F46E5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (icon, bg, fg) = _style;
    final catLabel = AnalyticsService.categoryLabel(assignment.category);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: fg.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
          const BoxShadow(
            color: Color(0x06000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: fg.withValues(alpha: 0.18),
            width: 1.3,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    EducationModuleIcon(
                      icon: icon,
                      size: 52,
                      background: bg,
                      foreground: fg,
                      radius: 16,
                    ),
                    Positioned(
                      top: -4,
                      left: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: fg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: fg.withValues(alpha: 0.35),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Text(
                          '$index',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        assignment.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: LulunaColors.onSurface,
                          height: 1.25,
                        ),
                      ),
                      if (!reduce) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: bg.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                catLabel,
                                style: textTheme.labelSmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                ),
                              ),
                            ),
                            if (HomeworkCatalog.isQuestionSession(assignment.skill))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${assignment.questionCount} Soru',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            SkillTierChip(tier: assignment.difficulty),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const LulunaForwardArrow(size: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
