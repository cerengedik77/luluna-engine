import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../data/models/student_profile.dart';
import '../../analytics/domain/analytics_models.dart';
import '../../assignments/domain/assignment_models.dart';

const teacherStudentAvatarPalette = <(Color, Color)>[
  (Color(0xFFDDE4FD), Color(0xFF3F51B5)),
  (Color(0xFFEEF4FF), Color(0xFF26408A)),
];

String? teacherLastStudyLabel(StudentAnalytics analytics) {
  DateTime? last;
  for (final a in analytics.attempts) {
    if (last == null || a.attemptedAt.isAfter(last)) last = a.attemptedAt;
  }
  for (final s in analytics.sessions) {
    if (last == null || s.finishedAt.isAfter(last)) last = s.finishedAt;
  }
  if (last == null) return null;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(last.year, last.month, last.day);
  if (day == today) return 'Son çalışma: Bugün';
  if (day == today.subtract(const Duration(days: 1))) {
    return 'Son çalışma: Dün';
  }
  return 'Son çalışma: ${day.day}.${day.month}';
}

({String text, Color color})? teacherHomeworkHint(
  String studentId,
  List<HomeworkAssignment> assignments,
) {
  final assigned = [
    for (final a in assignments)
      if (a.studentIds.contains(studentId)) a,
  ];
  final completed =
      assigned.where((a) => a.completedStudentIds.contains(studentId)).length;
  final open = assigned.length - completed;
  if (open > 0) {
    return (text: 'Yeni ödev bekliyor', color: const Color(0xFFD97706));
  }
  if (completed > 0) {
    return (text: '$completed ödev tamam', color: LulunaColors.button);
  }
  return null;
}

class TeacherStudentRowCard extends StatelessWidget {
  const TeacherStudentRowCard({
    super.key,
    required this.student,
    required this.avatarColors,
    required this.onTap,
    this.lastStudy,
    this.homeworkHint,
  });

  final StudentProfile student;
  final (Color, Color) avatarColors;
  final VoidCallback onTap;
  final String? lastStudy;
  final ({String text, Color color})? homeworkHint;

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
            color: avatarColors.$2.withValues(alpha: 0.20),
            width: 1.2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: LulunaRadius.cardBorder,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: avatarColors.$1,
                foregroundColor: avatarColors.$2,
                child: Text(
                  student.name.isNotEmpty
                      ? student.name.characters.first.toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                        children: [
                          if (lastStudy != null) TextSpan(text: lastStudy),
                          if (lastStudy != null && homeworkHint != null)
                            const TextSpan(text: '  ·  '),
                          if (homeworkHint != null)
                            TextSpan(
                              text: homeworkHint!.text,
                              style: TextStyle(
                                color: homeworkHint!.color,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          if (lastStudy == null && homeworkHint == null)
                            const TextSpan(text: 'Henüz çalışma yok'),
                        ],
                      ),
                    ),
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
