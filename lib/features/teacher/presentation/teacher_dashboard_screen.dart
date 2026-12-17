import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/text_utils.dart';
import '../../../data/models/student_profile.dart';
import '../../../data/providers.dart';
import '../../analytics/domain/analytics_models.dart';
import '../../analytics/presentation/analytics_providers.dart';
import '../../assignments/domain/assignment_models.dart';
import '../../assignments/presentation/assignment_providers.dart';
import '../../account/presentation/profile_screen.dart';
import '../../family/presentation/student_invite_ui.dart';
import 'teacher_student_row.dart';
import '../../../core/feature_flags.dart';
import '../../notifications/presentation/notification_providers.dart';

/// Öğretmen paneli — Stitch `stitch/teacher` ana sayfa.
class TeacherDashboardScreen extends ConsumerWidget {
  const TeacherDashboardScreen({super.key});

  static const _tools = <_TeacherTool>[
    _TeacherTool(
      title: 'Rutin Sıralama',
      subtitle: 'Günlük akış ve adım kartları',
      icon: Icons.menu,
      route: '/teacher/routines',
      iconBackground: Color(0xFFEDE9FE),
      iconColor: Color(0xFF7C3AED),
    ),
    _TeacherTool(
      title: 'Kavram Motoru',
      subtitle: 'Görsel ve semantik eşleme',
      icon: Icons.hub_outlined,
      route: '/teacher/concepts',
      iconBackground: Color(0xFFEEF4FF),
      iconColor: Color(0xFF26408A),
    ),
    _TeacherTool(
      title: 'Raporlar',
      subtitle: 'Öğrenci ilerleme özeti',
      icon: Icons.insights_outlined,
      route: '/teacher/reports',
      iconBackground: Color(0xFFE7E9FF),
      iconColor: Color(0xFF3F51B5),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final studentsAsync = ref.watch(teacherStudentsProvider);
    final overview = ref.watch(teacherAnalyticsOverviewProvider);
    final assignments = ref.watch(teacherAssignmentsProvider);
    ref.watch(teacherCloudRefreshProvider);
    final accessibility = ref.watch(educationAccessibilityProvider);
    final textTheme = Theme.of(context).textTheme;
    final reduce = accessibility.reducedDistractionMode;
    // Bekleyen ödevler için günlük takip hatırlatmasını güncel tut.
    unawaited(Future<void>.microtask(
      () => refreshTeacherFollowUp(read: ref.read),
    ));
    final rawName = auth?.displayName?.trim();
    final teacherName = TextUtils.fixTurkish(rawName);
    final studentCount = studentsAsync.asData?.value.length ?? 0;

    StudentAnalytics analyticsFor(String id) {
      for (final row in overview) {
        if (row.id == id) return row.analytics;
      }
      return const StudentAnalytics(
        studentId: '',
        sessions: [],
        attempts: [],
        byCategory: [],
      );
    }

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
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Öğretmen Paneli',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                            letterSpacing: -0.4,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      const HomeProfileButton(),
                    ],
                  ),
                ),
                const OfflineStatusBanner(),
                Text(
                  teacherName.isEmpty
                      ? 'Merhaba'
                      : 'Merhaba, $teacherName',
                  style: textTheme.headlineSmall?.copyWith(
                    fontSize: 26,
                    height: 32 / 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                if (!reduce) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Öğrencilerini yönet, materyal hazırla.',
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _StatPill(
                      label: '$studentCount Aktif Öğrenci',
                      showPulse: studentCount > 0,
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                studentsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => EducationHeroArea(
                    title: 'Yüklenemedi',
                    subtitle: reduce ? null : '$e',
                    icon: Icons.error_outline,
                    iconBackground: const Color(0xFFD8E2FF),
                    iconColor: LulunaColors.primaryContainer,
                    compact: true,
                  ),
                  data: (students) => _StudentsSection(
                    students: students,
                    assignments: assignments,
                    analyticsFor: analyticsFor,
                    onAddByCode: () => showTeacherRedeemInviteSheet(
                      context: context,
                      ref: ref,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Araçlar',
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 12),
                _HomeworkHeroCard(
                  subtitle: reduce
                      ? null
                      : 'Öğrencilere alıştırma, etkinlik ve bireysel ödevler ata',
                  onTap: () => context.push('/teacher/assignments'),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < _tools.length; i++) ...[
                  _ToolRowCard(
                    tool: _tools[i].route == '/teacher/concepts' &&
                            !FeatureFlags.paidFeatures
                        ? const _TeacherTool(
                            title: 'Kavram Motoru',
                            subtitle: 'Ücretli sürümde açılacak',
                            icon: Icons.lock_outline_rounded,
                            route: '/teacher/concepts',
                            iconBackground: Color(0xFFF1F5F9),
                            iconColor: Color(0xFF64748B),
                          )
                        : _tools[i],
                    showSubtitle: !reduce ||
                        (_tools[i].route == '/teacher/concepts' &&
                            !FeatureFlags.paidFeatures),
                    onTap: () => context.push(_tools[i].route),
                  ),
                  if (i != _tools.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentsSection extends StatelessWidget {
  const _StudentsSection({
    required this.students,
    required this.assignments,
    required this.analyticsFor,
    required this.onAddByCode,
  });

  final List<StudentProfile> students;
  final List<HomeworkAssignment> assignments;
  final StudentAnalytics Function(String id) analyticsFor;
  final VoidCallback onAddByCode;

  static const _previewCount = 2;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (students.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(textTheme, onSeeAll: null),
          const SizedBox(height: 12),
          _EmptyStudentsCard(onTap: onAddByCode),
        ],
      );
    }

    final visible = students.take(_previewCount).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(
          textTheme,
          onSeeAll: () => context.push('/teacher/students'),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < visible.length; i++) ...[
          TeacherStudentRowCard(
            student: visible[i],
            avatarColors: teacherStudentAvatarPalette[
                i % teacherStudentAvatarPalette.length],
            lastStudy: teacherLastStudyLabel(analyticsFor(visible[i].id)),
            homeworkHint: teacherHomeworkHint(visible[i].id, assignments),
            onTap: () => context.push('/teacher/student/${visible[i].id}'),
          ),
          const SizedBox(height: 10),
        ],
        _AddStudentButton(onTap: onAddByCode),
      ],
    );
  }

  Widget _header(TextTheme textTheme, {required VoidCallback? onSeeAll}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Öğrencilerim',
            style: textTheme.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: const Color(0xFF1E293B),
            ),
          ),
        ),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: LulunaColors.button,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Tümünü Gör',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
      ],
    );
  }
}

class _AddStudentButton extends StatelessWidget {
  const _AddStudentButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: LulunaRadius.cardBorder,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5FD),
            borderRadius: LulunaRadius.cardBorder,
            border: Border.all(
              color: const Color(0xFFD8E2FF),
              width: 1.2,
            ),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.person_add_alt_1_rounded,
                size: 19,
                color: LulunaColors.button,
              ),
              SizedBox(width: 8),
              Text(
                'Kod ile Yeni Öğrenci Ekle',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: LulunaColors.button,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, this.showPulse = false});

  final String label;
  final bool showPulse;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFFEEF2FB),
            Color(0x00EEF2FB),
          ],
        ),
        border: Border.all(
          color: const Color(0x334458AC),
          width: 0.9,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: showPulse ? const Color(0xFF22C55E) : const Color(0xFF4458AC),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF4458AC),
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeworkHeroCard extends StatelessWidget {
  const _HomeworkHeroCard({required this.onTap, this.subtitle});

  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: LulunaRadius.cardLargeBorder,
        boxShadow: LulunaShadows.hero,
      ),
      child: Material(
        color: LulunaColors.surfaceContainerLowest,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: LulunaRadius.cardLargeBorder,
          side: BorderSide(
            color: const Color(0xFF8299F7).withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
        clipBehavior: Clip.none,
        child: InkWell(
          onTap: onTap,
          borderRadius: LulunaRadius.cardLargeBorder,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
            child: Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFF8299F7),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x4D8299F7),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Ödevler',
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 16 / 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Positioned(
                top: -6,
                right: -6,
                child: LulunaForwardArrow(size: 48),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _ToolRowCard extends StatelessWidget {
  const _ToolRowCard({
    required this.tool,
    required this.onTap,
    required this.showSubtitle,
  });

  final _TeacherTool tool;
  final VoidCallback onTap;
  final bool showSubtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: LulunaRadius.cardBorder,
        boxShadow: LulunaShadows.card,
      ),
      child: Material(
        color: LulunaColors.surfaceContainerLowest,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: LulunaRadius.cardBorder,
          side: BorderSide(
            color: tool.iconColor.withValues(alpha: 0.20),
            width: 1.2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: LulunaRadius.cardBorder,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.all(16),
            child: Row(
            children: [
              EducationModuleIcon(
                icon: tool.icon,
                size: 48,
                background: tool.iconBackground,
                foreground: tool.iconColor,
                radius: 12,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tool.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    if (showSubtitle) ...[
                      const SizedBox(height: 2),
                      Text(
                        tool.subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const LulunaForwardArrow(size: 40),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _TeacherTool {
  const _TeacherTool({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.iconBackground,
    required this.iconColor,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final Color iconBackground;
  final Color iconColor;
}

class _EmptyStudentsCard extends StatelessWidget {
  const _EmptyStudentsCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'Öğrenci ekle - Henüz öğrenci yok',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: LulunaRadius.cardBorder,
          boxShadow: LulunaShadows.card,
        ),
        child: Material(
          color: LulunaColors.surfaceContainerLowest,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: LulunaRadius.cardBorder,
            side: BorderSide(
              color: const Color(0xFF4458AC).withValues(alpha: 0.20),
              width: 1.2,
            ),
          ),
          clipBehavior: Clip.none,
          child: InkWell(
            onTap: onTap,
            borderRadius: LulunaRadius.cardBorder,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 180),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FB),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1A4458AC),
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.groups_outlined,
                            size: 32,
                            color: Color(0xFF4458AC),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Henüz Öğrenci Yok',
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge?.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: Text(
                            'Veliden aldığınız davet kodunu girerek öğrenci ekleyebilirsiniz.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 16 / 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Positioned(
                    top: -6,
                    right: -6,
                    child: LulunaForwardArrow(size: 48),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
