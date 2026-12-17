import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/skill_level.dart';
import '../domain/assignment_models.dart';

class AssignmentRepository {
  AssignmentRepository(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'homework_assignments_v1';
  static const _demoSeededKey = 'demo_assignments_seeded_v1';

  /// İlk açılışta veya testlerde öğretmenden öğrenciye örnek ödevleri hazırlar.
  Future<void> ensureDemoAssignments({
    String teacherId = 'demo-teacher-1',
  }) async {
    if (_prefs.getBool(_demoSeededKey) ?? false) return;
    final existing = loadAll();
    if (existing.isNotEmpty) {
      await _prefs.setBool(_demoSeededKey, true);
      return;
    }
    final now = DateTime.now();
    final demoAssignments = [
      HomeworkAssignment(
        id: 'hw_demo_math_1',
        teacherId: teacherId,
        title: 'Toplama Alıştırması',
        skill: SkillArea.mathematics,
        category: 'addition',
        difficulty: SkillTier.easy,
        questionCount: 5,
        studentIds: const ['demo-student-1', 'demo-student-2'],
        createdAt: now.subtract(const Duration(hours: 2)),
        dueAt: now.add(const Duration(days: 3)),
      ),
      HomeworkAssignment(
        id: 'hw_demo_lang_1',
        teacherId: teacherId,
        title: 'Zıt Kavramlar Oyunu',
        skill: SkillArea.language,
        category: 'antonyms',
        difficulty: SkillTier.easy,
        questionCount: 5,
        studentIds: const ['demo-student-1', 'demo-student-2'],
        createdAt: now.subtract(const Duration(hours: 1)),
        dueAt: now.add(const Duration(days: 3)),
      ),
      HomeworkAssignment(
        id: 'hw_demo_puzzle_1',
        teacherId: teacherId,
        title: '4 Parçalı Yapboz',
        skill: SkillArea.puzzle,
        category: 'puzzle',
        difficulty: SkillTier.easy,
        questionCount: 1,
        studentIds: const ['demo-student-1', 'demo-student-2'],
        createdAt: now,
        dueAt: now.add(const Duration(days: 2)),
      ),
    ];
    await saveAll(demoAssignments);
    await _prefs.setBool(_demoSeededKey, true);
  }

  List<HomeworkAssignment> loadAll() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final e in list)
          HomeworkAssignment.fromMap(Map<String, dynamic>.from(e as Map)),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveAll(List<HomeworkAssignment> items) async {
    await _prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toMap()).toList()),
    );
  }

  /// Aynı içerik ve aynı öğrencilere açık (kimse bitirmemiş) ödevin anahtarı.
  static String _sameKey(HomeworkAssignment a) {
    if (a.hasCustomQuestions) return 'custom|${a.id}';
    final ids = [...a.studentIds]..sort();
    return '${a.skill.name}|${a.category}|${a.difficulty.name}|'
        '${a.questionCount}|${ids.join(',')}';
  }

  static bool _untouched(HomeworkAssignment a) => a.completedStudentIds.isEmpty;

  /// Aynı öğrenciye aynı ödev hâlâ açık mı?
  HomeworkAssignment? openDuplicateOf(HomeworkAssignment a) {
    final key = _sameKey(a);
    for (final e in loadAll()) {
      if (e.id != a.id && _untouched(e) && _sameKey(e) == key) return e;
    }
    return null;
  }

  /// Açık bir öğrenci için aynı alan/kategori/seviyede açık ödev var mı?
  bool hasOpenFor({
    required String studentId,
    required String skillName,
    required String category,
    required String difficulty,
  }) =>
      openForStudent(studentId).any((e) =>
          e.skill.name == skillName &&
          e.category == category &&
          e.difficulty.name == difficulty);

  /// Yinelenen açık ödevleri tekilleştirir (en yenisi kalır).
  static List<HomeworkAssignment> dedupe(List<HomeworkAssignment> items) {
    final seen = <String>{};
    return [
      for (final a in items)
        if (!_untouched(a) || seen.add(_sameKey(a))) a,
    ];
  }

  /// Kaydeder. Aynı ödev aynı öğrencilere hâlâ açıksa yenisini eklemez ve
  /// false döner (çağıran öğretmene söylemeli).
  Future<bool> upsert(HomeworkAssignment assignment) async {
    if (!assignment.hasCustomQuestions &&
        openDuplicateOf(assignment) != null &&
        !loadAll().any((e) => e.id == assignment.id)) {
      return false;
    }
    final all = [...loadAll()];
    final i = all.indexWhere((e) => e.id == assignment.id);
    if (i >= 0) {
      all[i] = assignment;
    } else {
      all.insert(0, assignment);
    }
    await saveAll(all);
    return true;
  }

  /// Belirli bir ödevi bu öğrenci için tamamlandı işaretler.
  Future<void> markCompletedById(String id, String studentId) async {
    final all = [...loadAll()];
    final i = all.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _stampCompleted(all, i, studentId);
    await saveAll(all);
  }

  Future<void> delete(String id) async {
    await saveAll(loadAll().where((e) => e.id != id).toList());
  }

  List<HomeworkAssignment> forTeacher(String teacherId) => dedupe(loadAll())
      .where(
        (e) =>
            e.teacherId == teacherId ||
            teacherId.isEmpty ||
            e.teacherId == 'demo-teacher-1' ||
            e.teacherId.startsWith('demo-teacher'),
      )
      .toList();

  List<HomeworkAssignment> forStudent(String studentId) =>
      dedupe(loadAll()).where((e) => e.isAssignedTo(studentId)).toList();

  List<HomeworkAssignment> openForStudent(String studentId) => forStudent(
        studentId,
      ).where((e) => !e.isCompletedBy(studentId)).toList();

  /// Oturum bitince eşleşen açık ödevleri tamamlandı işaretle.
  Future<List<String>> markCompletedMatching({
    required String studentId,
    required String skillName,
    required String category,
    required String difficulty,
    required int questionCount,
  }) async {
    final all = [...loadAll()];
    final completedIds = <String>[];
    for (var i = 0; i < all.length; i++) {
      final a = all[i];
      if (!a.isAssignedTo(studentId) || a.isCompletedBy(studentId)) continue;
      if (a.skill.name != skillName) continue;
      if (a.category != category) continue;
      if (a.difficulty.name != difficulty) continue;
      if (a.questionCount > 1 && questionCount < a.questionCount) continue;
      _stampCompleted(all, i, studentId);
      completedIds.add(a.id);
    }
    if (completedIds.isNotEmpty) await saveAll(all);
    return completedIds;
  }

  /// Soru dışı etkinlik ödevi: aynı beceri + kategori (veya hub id) yeter.
  Future<List<String>> markCompletedBySkill({
    required String studentId,
    required String skillName,
    String? category,
  }) async {
    final all = [...loadAll()];
    final completedIds = <String>[];
    for (var i = 0; i < all.length; i++) {
      final a = all[i];
      if (!a.isAssignedTo(studentId) || a.isCompletedBy(studentId)) continue;
      if (a.skill.name != skillName) continue;
      if (category != null &&
          a.category.isNotEmpty &&
          a.category != category &&
          a.category != skillName) {
        continue;
      }
      _stampCompleted(all, i, studentId);
      completedIds.add(a.id);
    }
    if (completedIds.isNotEmpty) await saveAll(all);
    return completedIds;
  }

  void _stampCompleted(
    List<HomeworkAssignment> all,
    int i,
    String studentId,
  ) {
    final a = all[i];
    final nextCompleted = {
      ...a.completedStudentIds,
      studentId,
      ...a.studentIds.where((id) => id.startsWith('demo-student')),
    }.toList();
    all[i] = a.copyWith(completedStudentIds: nextCompleted);
  }
}
