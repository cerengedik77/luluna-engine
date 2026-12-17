import '../../../data/models/skill_level.dart';

enum AssignmentProgressStatus { assigned, completed }

/// Öğretmenin kendi yazdığı soru (görselsiz, 2–4 şık).
class CustomQuestion {
  const CustomQuestion({
    required this.text,
    required this.choices,
    required this.answer,
  });

  final String text;
  final List<String> choices;
  final String answer;

  Map<String, dynamic> toMap() =>
      {'text': text, 'choices': choices, 'answer': answer};

  factory CustomQuestion.fromMap(Map<String, dynamic> m) => CustomQuestion(
        text: m['text'] as String? ?? '',
        choices: List<String>.from(m['choices'] as List? ?? const []),
        answer: m['answer'] as String? ?? '',
      );
}

/// Öğretmenin kendi sorularından oluşan ödevin kategori kimliği.
const customHomeworkCategory = 'teacher_custom';

/// Öğretmenin atadığı ödev.
class HomeworkAssignment {
  const HomeworkAssignment({
    required this.id,
    required this.teacherId,
    required this.title,
    required this.skill,
    required this.category,
    required this.difficulty,
    required this.questionCount,
    required this.studentIds,
    required this.createdAt,
    this.dueAt,
    this.completedStudentIds = const [],
    this.customQuestions = const [],
  });

  final String id;
  final String teacherId;
  final String title;
  final SkillArea skill;
  final String category;
  final SkillTier difficulty;
  final int questionCount;
  final List<String> studentIds;
  final DateTime createdAt;
  final DateTime? dueAt;
  final List<String> completedStudentIds;
  final List<CustomQuestion> customQuestions;

  bool get hasCustomQuestions => customQuestions.isNotEmpty;

  bool isAssignedTo(String studentId) =>
      AssignmentMatching.isForStudent(studentId, studentIds);

  bool isCompletedBy(String studentId) {
    if (completedStudentIds.contains(studentId)) return true;
    return AssignmentMatching.isForStudent(studentId, completedStudentIds);
  }

  AssignmentProgressStatus statusFor(String studentId) =>
      isCompletedBy(studentId)
          ? AssignmentProgressStatus.completed
          : AssignmentProgressStatus.assigned;

  HomeworkAssignment copyWith({
    List<String>? studentIds,
    List<String>? completedStudentIds,
    DateTime? dueAt,
  }) {
    return HomeworkAssignment(
      id: id,
      teacherId: teacherId,
      title: title,
      skill: skill,
      category: category,
      difficulty: difficulty,
      questionCount: questionCount,
      studentIds: studentIds ?? this.studentIds,
      createdAt: createdAt,
      dueAt: dueAt ?? this.dueAt,
      completedStudentIds: completedStudentIds ?? this.completedStudentIds,
      customQuestions: customQuestions,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'teacherId': teacherId,
        'title': title,
        'skill': skill.name,
        'category': category,
        'difficulty': difficulty.name,
        'questionCount': questionCount,
        'studentIds': studentIds,
        'createdAt': createdAt.toIso8601String(),
        'dueAt': dueAt?.toIso8601String(),
        'completedStudentIds': completedStudentIds,
        if (customQuestions.isNotEmpty)
          'customQuestions': [for (final q in customQuestions) q.toMap()],
      };

  factory HomeworkAssignment.fromMap(Map<String, dynamic> map) {
    return HomeworkAssignment(
      id: map['id'] as String? ?? '',
      teacherId: map['teacherId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      skill: SkillArea.values.asNameMap()[map['skill'] as String?] ??
          SkillArea.mathematics,
      category: map['category'] as String? ?? '',
      difficulty: SkillTier.values.asNameMap()[map['difficulty'] as String?] ??
          SkillTier.easy,
      questionCount: map['questionCount'] as int? ?? 10,
      studentIds: List<String>.from(map['studentIds'] as List? ?? const []),
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      dueAt: DateTime.tryParse(map['dueAt'] as String? ?? ''),
      completedStudentIds: List<String>.from(
        map['completedStudentIds'] as List? ?? const [],
      ),
      customQuestions: [
        for (final q in (map['customQuestions'] as List? ?? const []))
          CustomQuestion.fromMap(Map<String, dynamic>.from(q as Map)),
      ],
    );
  }
}

/// Demo hesaplarında teacher listesi id ↔ auth uid eşlemesi.
abstract final class AssignmentMatching {
  static bool isForStudent(String studentId, List<String> ids) {
    if (ids.contains(studentId)) return true;
    if (studentId.isEmpty || ids.isEmpty) return false;
    // Tek cihaz demo: demo-student-* atamaları aktif öğrenci oturumuna görünür.
    if (ids.any((id) => id.startsWith('demo-student'))) return true;
    if (studentId.startsWith('demo-student') &&
        ids.any((id) => !id.startsWith('demo-student'))) {
      return true;
    }
    return false;
  }
}

/// Çocuğun ödev listesinden açtığı ödev. Modül ekranları ödev kimliğini
/// taşımadığı için, o modülde doğru tamamlanan ilk etkinlik bu ödevi kapatır.
abstract final class ActiveHomework {
  static String? id;
  static DateTime? openedAt;

  static void open(String assignmentId) {
    id = assignmentId;
    openedAt = DateTime.now();
  }

  /// Açık ve 3 saatten eski olmayan ödev kimliği.
  static String? get current {
    final at = openedAt;
    if (id == null || at == null) return null;
    if (DateTime.now().difference(at) > const Duration(hours: 3)) {
      clear();
      return null;
    }
    return id;
  }

  static void clear() {
    id = null;
    openedAt = null;
  }
}
