import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../data/providers.dart';
import '../../analytics/domain/analytics_models.dart';
import '../../analytics/presentation/analytics_providers.dart';
import '../../assignments/presentation/assignment_providers.dart';
import '../../family/presentation/student_invite_ui.dart';
import 'teacher_student_row.dart';

/// Öğretmen — tüm öğrenciler listesi (Stitch öğretmen kart dili).
class TeacherStudentsListScreen extends ConsumerWidget {
  const TeacherStudentsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentsAsync = ref.watch(teacherStudentsProvider);
    final overview = ref.watch(teacherAnalyticsOverviewProvider);
    final assignments = ref.watch(teacherAssignmentsProvider);
    final accessibility = ref.watch(educationAccessibilityProvider);
    final textTheme = Theme.of(context).textTheme;
    final count = studentsAsync.asData?.value.length ?? 0;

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

    Widget header() => EducationHubHeader(
          title: 'Öğrencilerim',
          onBack: () => lulunaGoBack(
            context,
            fallbackLocation: '/teacher',
          ),
          trailing: IconButton(
            tooltip: 'Kod ile öğrenci bağla',
            onPressed: () => showTeacherRedeemInviteSheet(
              context: context,
              ref: ref,
            ),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            color: LulunaColors.button,
          ),
        );

    return EducationAccessibilityScope(
      textScale: accessibility.textScaleFactor,
      highContrast: accessibility.highContrast,
      child: Scaffold(
        body: LulunaAtmosphericBackground(
          studentHome: true,
          child: SafeArea(
            child: studentsAsync.when(
              loading: () => ListView(
                padding: const EdgeInsets.only(bottom: 40),
                children: [
                  header(),
                  const SizedBox(
                    height: 240,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              ),
              error: (e, _) => ListView(
                padding: const EdgeInsets.only(bottom: 40),
                children: [
                  header(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: EducationHeroArea(
                      title: 'Yüklenemedi',
                      subtitle: '$e',
                      icon: Icons.error_outline,
                      iconBackground: const Color(0xFFD8E2FF),
                      iconColor: LulunaColors.primaryContainer,
                      compact: true,
                    ),
                  ),
                ],
              ),
              data: (students) {
                if (students.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.only(bottom: 40),
                    children: [
                      header(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: EducationHeroArea(
                          title: 'Henüz Öğrenci Yok',
                          subtitle:
                              'Veliden aldığınız davet kodunu girerek öğrenci ekleyin.',
                          icon: Icons.groups_outlined,
                          iconBackground: const Color(0xFFD8E2FF),
                          iconColor: LulunaColors.button,
                          compact: true,
                          ctaLabel: 'Kod ile bağla',
                          ctaIcon: Icons.person_add_alt_1_rounded,
                          onTap: () => showTeacherRedeemInviteSheet(
                            context: context,
                            ref: ref,
                          ),
                        ),
                      ),
                    ],
                  );
                }
                return ListView(
                  padding: const EdgeInsets.only(bottom: 40),
                  children: [
                    header(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '$count Aktif Öğrenci',
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (var i = 0; i < students.length; i++) ...[
                            TeacherStudentRowCard(
                              student: students[i],
                              avatarColors: teacherStudentAvatarPalette[
                                  i % teacherStudentAvatarPalette.length],
                              lastStudy: teacherLastStudyLabel(
                                analyticsFor(students[i].id),
                              ),
                              homeworkHint: teacherHomeworkHint(
                                students[i].id,
                                assignments,
                              ),
                              onTap: () => context.push(
                                '/teacher/student/${students[i].id}',
                              ),
                            ),
                            if (i != students.length - 1)
                              const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
