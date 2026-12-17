import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/skill_level.dart';
import '../domain/assignment_models.dart';
import '../domain/homework_catalog.dart';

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
  /// [aliases]: aynı çocuğun diğer kimlikleri (veli oturumu, bulut kaydı).
  Future<bool> markCompletedById(
    String id,
    String studentId, {
    Set<String> aliases = const {},
  }) async {
    final all = [...loadAll()];
    final i = all.indexWhere((e) => e.id == id);
    if (i < 0) return false;
    _stampCompleted(all, i, {studentId, ...aliases});
    await saveAll(all);
    return true;
  }

  /// Buluttan gelen durumla birleştirir: yeni ödevleri ekler, tamamlanan
  /// öğrencileri işler. Cihazdaki tamamlanma kaydı silinmez.
  Future<bool> mergeRemote(List<HomeworkAssignment> remote) async {
    if (remote.isEmpty) return false;
    final all = [...loadAll()];
    var changed = false;
    for (final r in remote) {
      final i = all.indexWhere((e) => e.id == r.id);
      if (i < 0) {
        all.insert(0, r);
        changed = true;
        continue;
      }
      final local = all[i];
      final done = {...local.completedStudentIds, ...r.completedStudentIds};
      final ids = {...local.studentIds, ...r.studentIds};
      if (done.length != local.completedStudentIds.length ||
          ids.length != local.studentIds.length) {
        all[i] = local.copyWith(
          completedStudentIds: done.toList(),
          studentIds: ids.toList(),
        );
        changed = true;
      }
    }
    if (changed) await saveAll(all);
    return changed;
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

  static bool _assignedToAny(HomeworkAssignment a, Set<String> ids) =>
      ids.any((id) => id.isNotEmpty && a.isAssignedTo(id));

  static bool _completedByAny(HomeworkAssignment a, Set<String> ids) =>
      ids.any((id) => id.isNotEmpty && a.isCompletedBy(id));

  /// Soru oturumu bitince eşleşen açık ödevleri tamamlandı işaretle.
  /// Soru bankası ödevdeki sayıdan az soru verebildiği için oturumun
  /// bitmesi yeterlidir; sayı şartı aranmaz.
  Future<List<String>> markCompletedMatching({
    required String studentId,
    required String skillName,
    required String category,
    required String difficulty,
    required int questionCount,
    Set<String> aliases = const {},
  }) async {
    final ids = {studentId, ...aliases};
    final all = [...loadAll()];
    final completedIds = <String>[];
    for (var i = 0; i < all.length; i++) {
      final a = all[i];
      if (a.hasCustomQuestions) continue;
      if (!_assignedToAny(a, ids) || _completedByAny(a, ids)) continue;
      if (a.skill.name != skillName) continue;
      if (a.category != category) continue;
      if (a.difficulty.name != difficulty) continue;
      _stampCompleted(all, i, ids);
      completedIds.add(a.id);
    }
    if (completedIds.isNotEmpty) await saveAll(all);
    return completedIds;
  }

  /// Soru dışı etkinlik ödevi: aynı alan ve kategori (veya modül) yeter.
  Future<List<String>> markCompletedBySkill({
    required String studentId,
    required String skillName,
    String? category,
    Set<String> aliases = const {},
  }) async {
    final ids = {studentId, ...aliases};
    final all = [...loadAll()];
    final completedIds = <String>[];
    for (var i = 0; i < all.length; i++) {
      final a = all[i];
      if (a.hasCustomQuestions) continue;
      if (HomeworkCatalog.isQuestionSession(a.skill)) continue;
      if (!_assignedToAny(a, ids) || _completedByAny(a, ids)) continue;
      if (!HomeworkCatalog.attemptFits(
        assignedSkill: a.skill,
        assignedCategory: a.category,
        attemptSkill: skillName,
        attemptCategory: category ?? '',
      )) {
        continue;
      }
      _stampCompleted(all, i, ids);
      completedIds.add(a.id);
    }
    if (completedIds.isNotEmpty) await saveAll(all);
    return completedIds;
  }

  /// Çocuğun bütün kimliklerini ve ödevde kayıtlı olan karşılığını işler;
  /// böylece hem çocuk hem öğretmen ekranı ödevi tamamlandı görür.
  void _stampCompleted(
    List<HomeworkAssignment> all,
    int i,
    Set<String> ids,
  ) {
    final a = all[i];
    final clean = ids.where((e) => e.isNotEmpty).toSet();
    final nextCompleted = {
      ...a.completedStudentIds,
      ...clean,
      ...a.studentIds.where(
        (sid) =>
            sid.startsWith('demo-student') ||
            clean.any((id) => AssignmentMatching.isForStudent(id, [sid])),
      ),
    }.toList();
    all[i] = a.copyWith(completedStudentIds: nextCompleted);
  }
}
