import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/education_question.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/models/student_profile.dart';
import '../../../data/providers.dart';
import '../../analytics/data/activity_session_repository.dart';
import '../../analytics/domain/analytics_models.dart';
import '../../analytics/presentation/analytics_refresh.dart';
import '../../assignments/presentation/assignment_providers.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../../language/data/language_categories.dart';
import '../../language/data/language_question_generator.dart';
import '../../mathematics/data/math_question_generator.dart';
import '../../engine/presentation/engine_providers.dart';
import '../data/activity_attempt_repository.dart';
import '../data/curriculum_question_repository.dart';
import '../data/student_skill_level_repository.dart';
import '../domain/activity_engine.dart';
import '../domain/activity_models.dart';
import '../domain/level_suggestion.dart';
import '../domain/question_selection.dart';
import '../../placement/domain/placement.dart';
import '../../assignments/domain/assignment_models.dart';
import '../../assignments/domain/homework_catalog.dart';
import '../../consent/pilot_consent.dart';
import '../../../data/models/family_linking.dart';

final activityAttemptRepositoryProvider =
    Provider<ActivityAttemptRepository>((ref) {
  return ActivityAttemptRepository(
    ref.watch(sharedPreferencesProvider),
    onAppended: (attempt) async {
      final area = SkillArea.values.asNameMap()[attempt.skill];
      // Giriş değerlendirmesi ve öğretmen soruları kendi akışını yönetir.
      final special = isPlacementAttempt(attempt) ||
          attempt.category == customHomeworkCategory;
      // Soru oturumu dışındaki modüller de ortak deneme formatına girer;
      // matematik ve Türkçe oturumları motora kendileri bildirir.
      if (!special &&
          area != SkillArea.mathematics &&
          area != SkillArea.language) {
        ref.read(liveEngineProvider.notifier).recordModuleAttempt(attempt);
      }
      // Veli gelişim takibine ve öğretmenle paylaşıma rıza vermediyse deneme
      // buluta gönderilmez (cihazda kalır).
      final consent = ref.read(pilotConsentProvider);
      if (behavioralDataAllowed(consent) && teacherSharingAllowed(consent)) {
        unawaited(ref.read(educationProgressSyncProvider).pushAttempt(attempt));
      }
      // Ödev yalnızca doğru tamamlamada bitsin — yanlış deneme kaydı ödevi kapatmasın.
      if (!special &&
          attempt.correct &&
          area != SkillArea.mathematics &&
          area != SkillArea.language) {
        final repo = ref.read(assignmentRepositoryProvider);
        final aliases = childIdentityIds(ref.read);
        final done = <String>[];
        // Çocuk ödevi listeden açtıysa o ödev kapanır.
        final active = ActiveHomework.current;
        if (active != null) {
          final a = repo.loadAll().where((e) => e.id == active).firstOrNull;
          if (a != null &&
              !a.hasCustomQuestions &&
              HomeworkCatalog.attemptFits(
                assignedSkill: a.skill,
                assignedCategory: a.category,
                attemptSkill: attempt.skill,
                attemptCategory: attempt.category,
              ) &&
              await repo.markCompletedById(
                active,
                attempt.studentId,
                aliases: aliases,
              )) {
            done.add(active);
            ActiveHomework.clear();
          }
        }
        done.addAll(await repo.markCompletedBySkill(
          studentId: attempt.studentId,
          skillName: attempt.skill,
          category: attempt.category,
          aliases: aliases,
        ));
        ref.read(assignmentRefreshProvider.notifier).bump();
        unawaited(pushHomeworkCompletion(ref.read, done));
        unawaited(refreshHomeworkReminders(read: ref.read));
        unawaited(notifyHomeworkCompleted(read: ref.read, ids: done));
      }
      ref.read(analyticsRefreshProvider.notifier).bump();
    },
  );
});

final activitySessionRepositoryProvider =
    Provider<ActivitySessionRepository>((ref) {
  return ActivitySessionRepository(
    ref.watch(sharedPreferencesProvider),
    onAppended: (event) async {
      await ref.read(educationProgressSyncProvider).pushSession(event);
      ref.read(analyticsRefreshProvider.notifier).bump();
    },
  );
});

final curriculumQuestionRepositoryProvider =
    Provider<CurriculumQuestionRepository>((ref) {
  return CurriculumQuestionRepository();
});

final studentSkillLevelRepositoryProvider =
    Provider<StudentSkillLevelRepository>((ref) {
  return StudentSkillLevelRepository(ref.watch(sharedPreferencesProvider));
});

final skillLevelRefreshProvider =
    NotifierProvider<SkillLevelRefreshNotifier, int>(
  SkillLevelRefreshNotifier.new,
);

class SkillLevelRefreshNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final mathQuestionGeneratorProvider = Provider<MathQuestionGenerator>(
  (ref) => MathQuestionGenerator(),
);

final languageQuestionGeneratorProvider = Provider<LanguageQuestionGenerator>(
  (ref) => LanguageQuestionGenerator(),
);

final levelSuggestionEngineProvider = Provider<LevelSuggestionEngine>(
  (ref) => const LevelSuggestionEngine(),
);

/// Öğrenci için onaylı skill_key → tier haritası (repo + profil birleşimi).
final approvedSkillTiersProvider =
    Provider.family<Map<String, SkillTier>, String>((ref, studentId) {
  ref.watch(skillLevelRefreshProvider);
  final fromRepo =
      ref.watch(studentSkillLevelRepositoryProvider).tiersByKey(studentId);
  final profile = ref.watch(teacherStudentsProvider).asData?.value;
  StudentProfile? match;
  if (profile != null) {
    for (final s in profile) {
      if (s.id == studentId) {
        match = s;
        break;
      }
    }
  }
  match ??= ref.watch(currentStudentProfileProvider).asData?.value;
  final merged = <String, SkillTier>{};
  if (match != null) {
    for (final row in match.skillLevels) {
      merged[row.effectiveSkillKey] = row.tier;
    }
  }
  merged.addAll(fromRepo);
  return merged;
});

/// Öğretmen paneli: sistem önerileri (otomatik uygulanmaz).
final levelSuggestionsProvider =
    Provider.family<List<LevelSuggestion>, String>((ref, studentId) {
  ref.watch(skillLevelRefreshProvider);
  final attempts =
      ref.watch(activityAttemptRepositoryProvider).forStudent(studentId);
  final current = ref.watch(approvedSkillTiersProvider(studentId));
  return ref.watch(levelSuggestionEngineProvider).suggestAll(
        attempts: attempts,
        studentId: studentId,
        currentBySkillKey: current,
      );
});

class ActivityLaunchArgs {
  const ActivityLaunchArgs({
    required this.skill,
    required this.category,
    required this.difficulty,
    this.count = 10,
    this.assignmentId,
    this.presetQuestions,
  });

  final SkillArea skill;
  final String category;
  final SkillTier difficulty;
  final int count;
  final String? assignmentId;

  /// Hazır soru listesi (fotoğraf quiz). Doluysa müfredat/üretici atlanır.
  final List<EducationQuestion>? presetQuestions;
}

class ActivitySessionState {
  const ActivitySessionState({
    required this.startedAt,
    this.engine,
    this.lastFeedback,
    this.finished = false,
    this.result,
    this.assignmentId,
    this.preparing = false,
    this.preparingMessage,
  });

  final ActivityEngine? engine;
  final DateTime startedAt;
  final AnswerEvaluation? lastFeedback;
  final bool finished;
  final ActivitySessionResult? result;
  final String? assignmentId;
  final bool preparing;
  final String? preparingMessage;

  EducationQuestion get current => engine!.current;

  /// Oturum bittiyse null — UI rebuild sırasında RangeError önler.
  EducationQuestion? get currentOrNull {
    final e = engine;
    if (e == null || finished || e.isComplete) return null;
    return e.current;
  }

  int get index => engine?.index ?? 0;
  int get total => engine?.total ?? 0;
  bool get isReady => !preparing && engine != null;
}

class ActivitySessionNotifier extends Notifier<ActivitySessionState?> {
  @override
  ActivitySessionState? build() => null;

  Future<void> start(ActivityLaunchArgs args) async {
    final authId = FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final profileId =
        ref.read(currentStudentProfileProvider).asData?.value?.id;
    final studentId =
        (profileId != null && profileId.isNotEmpty) ? profileId : authId;

    final preset = args.presetQuestions;
    if (preset != null && preset.isNotEmpty) {
      final engine = ActivityEngine(
        studentId: studentId,
        questions: preset.map((q) => q.withShuffledChoices()).toList(),
      )..markQuestionStarted();
      _startEngine(studentId, args, engine);
      state = ActivitySessionState(
        engine: engine,
        startedAt: DateTime.now(),
        assignmentId: args.assignmentId,
      );
      return;
    }

    state = ActivitySessionState(
      startedAt: DateTime.now(),
      assignmentId: args.assignmentId,
      preparing: true,
      preparingMessage: 'Sorular ve eğitici görseller hazırlanıyor…',
    );

    final generator = args.skill == SkillArea.mathematics
        ? ref.read(mathQuestionGeneratorProvider)
        : ref.read(languageQuestionGeneratorProvider);
    final attempts =
        ref.read(activityAttemptRepositoryProvider).forStudent(studentId);
    final excludeIds = QuestionSelection.recentQuestionIds(
      attempts: attempts,
      category: args.category,
      difficulty: args.difficulty.name,
    );

    final curriculum = ref.read(curriculumQuestionRepositoryProvider);
    // Müfredat: offline havuz. Görsel varsa Gemini yok; yoksa görselsiz göster.
    // Öğretmen AI pipeline (Bölüm 9) bu yoldan geçmez.
    List<EducationQuestion>? questions;
    if (LanguageCategories.isFlatSession(args.category)) {
      // 5N1K: seviye yok — tüm benzersiz sorular birer kez, karışık sıra.
      final unique = await curriculum.pickAllUnique(
        skill: args.skill,
        category: args.category,
      );
      if (unique != null && unique.isNotEmpty) {
        questions = [...unique]..shuffle();
        debugPrint(
          '[Session] ${args.category} → ${questions.length} benzersiz soru',
        );
      }
    }
    questions ??= await curriculum.pickReady(
      skill: args.skill,
      category: args.category,
      difficulty: args.difficulty,
      count: args.count,
      excludeIds: excludeIds,
    );
    questions ??= await curriculum.pickBank(
      skill: args.skill,
      category: args.category,
      difficulty: args.difficulty,
      count: args.count,
      excludeIds: excludeIds,
    );
    if (questions == null) {
      questions = generator.generate(
        category: args.category,
        difficulty: args.difficulty,
        count: args.count,
        excludeIds: excludeIds,
      );
      debugPrint(
        '[Session] müfredat seed yok → yerel ${questions.length} soru '
        '(görsel batch script ile üretilecek)',
      );
    }

    questions = QuestionSelection.dedupeSession(questions)
        .map((q) => q.withShuffledChoices())
        .toList();
    final engine = ActivityEngine(
      studentId: studentId,
      questions: questions,
    )..markQuestionStarted();
    _startEngine(studentId, args, engine);
    state = ActivitySessionState(
      engine: engine,
      startedAt: DateTime.now(),
      assignmentId: args.assignmentId,
    );
  }

  Future<AnswerEvaluation?> submit(String answer) async {
    final current = state;
    if (current == null || current.finished || current.engine == null) {
      return null;
    }
    final engine = current.engine!;
    final eval = engine.submit(answer);
    // Motor önce görür: ipucu düzeyi buluta giden kayda eklenebilsin.
    final live = ref.read(liveEngineProvider.notifier);
    live.onAnswer(eval.attempt);
    await ref.read(activityAttemptRepositoryProvider).append(eval.attempt);
    if (eval.finished) {
      live.endSession(completed: true);
    } else if (eval.correct) {
      live.onQuestionShown(engine.current.id);
    }
    if (eval.finished) {
      final result = engine.result();
      final event = ActivitySessionEvent.fromResult(
        id: 'sess_${DateTime.now().millisecondsSinceEpoch}',
        studentId: engine.studentId,
        activityId: '${result.skill}_${result.category}',
        result: result,
        startedAt: current.startedAt,
      );
      await ref.read(activitySessionRepositoryProvider).append(event);
      ref.read(analyticsRefreshProvider.notifier).bump();
      final repo = ref.read(assignmentRepositoryProvider);
      final aliases = childIdentityIds(ref.read);
      final done = <String>[];
      // Ödevden açılan oturum: kimlikle kapat (eşleşme aranmaz).
      final hwId = current.assignmentId;
      if (hwId != null &&
          hwId.isNotEmpty &&
          await repo.markCompletedById(
            hwId,
            engine.studentId,
            aliases: aliases,
          )) {
        done.add(hwId);
        if (ActiveHomework.current == hwId) ActiveHomework.clear();
      }
      for (final id in await repo.markCompletedMatching(
        studentId: engine.studentId,
        skillName: result.skill,
        category: result.category,
        difficulty: result.difficulty,
        questionCount: result.total,
        aliases: aliases,
      )) {
        if (!done.contains(id)) done.add(id);
      }
      ref.read(assignmentRefreshProvider.notifier).bump();
      unawaited(pushHomeworkCompletion(ref.read, done));
      unawaited(refreshHomeworkReminders(read: ref.read));
      unawaited(notifyHomeworkCompleted(read: ref.read, ids: done));
      state = ActivitySessionState(
        engine: engine,
        startedAt: current.startedAt,
        lastFeedback: eval,
        finished: true,
        result: result,
        assignmentId: current.assignmentId,
      );
    } else {
      engine.markQuestionStarted();
      state = ActivitySessionState(
        engine: engine,
        startedAt: current.startedAt,
        lastFeedback: eval,
        assignmentId: current.assignmentId,
      );
    }
    return eval;
  }

  void clearFeedback() {
    final current = state;
    if (current == null || current.engine == null) return;
    state = ActivitySessionState(
      engine: current.engine,
      startedAt: current.startedAt,
      finished: current.finished,
      result: current.result,
      assignmentId: current.assignmentId,
    );
  }

  void reset() {
    // Oturum bitmeden çıkıldıysa motor bunu erken çıkış olarak kaydeder.
    ref.read(liveEngineProvider.notifier).endSession(completed: false);
    state = null;
  }

  /// LuLuna motorunu bu oturum için başlatır (olay kaydı + uyarlama).
  void _startEngine(
    String studentId,
    ActivityLaunchArgs args,
    ActivityEngine engine,
  ) {
    final live = ref.read(liveEngineProvider.notifier);
    live.startSession(
      studentId: studentId,
      category: args.category,
      skill: args.skill.name,
      difficulty: args.difficulty.name,
      history:
          ref.read(activityAttemptRepositoryProvider).forStudent(studentId),
      waitMs:
          ref.read(educationAccessibilityProvider).hintDelaySeconds * 1000,
    );
    live.onQuestionShown(engine.current.id);
  }
}

final activitySessionProvider =
    NotifierProvider<ActivitySessionNotifier, ActivitySessionState?>(
  ActivitySessionNotifier.new,
);
