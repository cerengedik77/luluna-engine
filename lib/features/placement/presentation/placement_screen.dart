import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../data/models/education_question.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../analytics/presentation/analytics_refresh.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../domain/placement.dart';
import '../../../data/models/family_linking.dart';

/// Oyunların kullandığı öğrenci kimliği (profil varsa profil, yoksa oturum).
final placementStudentIdProvider = Provider.autoDispose<String>((ref) {
  final authId = FamilyLinking.childIdFor(ref.watch(authStateProvider)?.userId);
  final profileId = ref.watch(currentStudentProfileProvider).asData?.value?.id;
  return (profileId != null && profileId.isNotEmpty) ? profileId : authId;
});

/// Öğrencinin kayıtlı giriş değerlendirmesi sonuçları.
final placementResultsProvider =
    Provider.family<List<PlacementSkillResult>, String>((ref, studentId) {
  ref.watch(analyticsRefreshProvider);
  return PlacementRules.fromAttempts(
    ref.watch(activityAttemptRepositoryProvider).forStudent(studentId),
  );
});

/// Yetişkin gözlemi cevapları.
final placementObservationsProvider =
    Provider.family<Map<String, ObservationAnswer>, String>((ref, studentId) {
  ref.watch(analyticsRefreshProvider);
  return observationsFromAttempts(
    ref.watch(activityAttemptRepositoryProvider).forStudent(studentId),
  );
});

String _prereqKey(String studentId) => 'placement_prereq_v1_$studentId';

/// Ön koşul cevapları (yetişkin işaretler). Yoksa null.
List<bool>? loadPrerequisites(WidgetRef ref, String studentId) {
  final raw =
      ref.read(sharedPreferencesProvider).getString(_prereqKey(studentId));
  if (raw == null) return null;
  try {
    final m = jsonDecode(raw) as Map<String, dynamic>;
    return [for (final v in (m['answers'] as List)) v == true];
  } catch (_) {
    return null;
  }
}

enum _Stage { intro, prerequisites, notSuitable, observation, running, done }

class PlacementScreen extends ConsumerStatefulWidget {
  const PlacementScreen({super.key});

  @override
  ConsumerState<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends ConsumerState<PlacementScreen> {
  _Stage _stage = _Stage.intro;
  final _prereq = List<bool?>.filled(placementPrerequisites.length, null);
  final Map<String, ObservationAnswer> _obs = {};

  List<EducationQuestion> _bank = const [];
  int _skillIndex = 0;
  final Map<SkillTier, int> _asked = {};
  final Map<SkillTier, int> _correct = {};
  final Set<String> _usedIds = {};
  EducationQuestion? _current;
  DateTime _shownAt = DateTime.now();
  final List<PlacementSkillResult> _results = [];
  bool _saving = false;

  String get _studentId => ref.read(placementStudentIdProvider);

  Future<void> _savePrereq() async {
    await ref.read(sharedPreferencesProvider).setString(
          _prereqKey(_studentId),
          jsonEncode({
            'date': DateTime.now().toIso8601String(),
            'answers': [for (final v in _prereq) v == true],
          }),
        );
  }

  Future<void> _start() async {
    final all = await ref.read(curriculumQuestionRepositoryProvider).load();
    _bank = [
      for (final q in all)
        if (q.choices.length >= 2 && q.correctAnswer.isNotEmpty) q,
    ];
    _skillIndex = 0;
    _results.clear();
    if (!mounted) return;
    setState(() {
      _stage = _Stage.running;
      _beginSkill();
    });
  }

  Set<SkillTier> _available(String category) => {
        for (final q in _bank)
          if (q.category == category) q.difficulty,
      };

  void _beginSkill() {
    _asked.clear();
    _correct.clear();
    _nextQuestion();
  }

  void _nextQuestion() {
    while (_skillIndex < placementSkills.length) {
      final skill = placementSkills[_skillIndex];
      final tier = PlacementRules.nextTier(
        asked: _asked,
        correct: _correct,
        available: _available(skill.category),
      );
      if (tier != null) {
        final pool = [
          for (final q in _bank)
            if (q.category == skill.category &&
                q.difficulty == tier &&
                !_usedIds.contains(q.id))
              q,
        ]..shuffle();
        if (pool.isNotEmpty) {
          final q = pool.first;
          _usedIds.add(q.id);
          _current = q.withShuffledChoices();
          _shownAt = DateTime.now();
          return;
        }
      }
      _finishSkill();
    }
    _current = null;
    unawaited(_complete());
  }

  void _finishSkill({bool skipped = false}) {
    final skill = placementSkills[_skillIndex];
    if (!skipped && _asked.isNotEmpty) {
      _results.add(PlacementSkillResult(
        category: skill.category,
        askedByTier: Map.of(_asked),
        correctByTier: Map.of(_correct),
        level: PlacementRules.level(asked: _asked, correct: _correct),
      ));
    }
    _skillIndex++;
    _asked.clear();
    _correct.clear();
  }

  Future<void> _answer(String given) async {
    final q = _current;
    if (q == null) return;
    final now = DateTime.now();
    final ok = given.isNotEmpty &&
        given.trim().toLowerCase() == q.correctAnswer.trim().toLowerCase();
    _asked[q.difficulty] = (_asked[q.difficulty] ?? 0) + 1;
    if (ok) _correct[q.difficulty] = (_correct[q.difficulty] ?? 0) + 1;
    final attempt = ActivityAttempt(
      id: 'plc_${q.id}_${now.millisecondsSinceEpoch}',
      studentId: _studentId,
      skill: q.skill.name,
      category: q.category,
      difficulty: q.difficulty.name,
      questionId: '$placementQuestionPrefix${q.id}',
      givenAnswer: given,
      correct: ok,
      attemptedAt: now,
      durationMs: now.difference(_shownAt).inMilliseconds,
    );
    await ref.read(activityAttemptRepositoryProvider).append(attempt);
    if (!mounted) return;
    setState(_nextQuestion);
  }

  void _skipSkill() {
    setState(() {
      _finishSkill(skipped: true);
      _nextQuestion();
    });
  }

  Future<void> _complete() async {
    if (_saving) return;
    _saving = true;
    final repo = ref.read(studentSkillLevelRepositoryProvider);
    for (final r in _results) {
      final skill =
          placementSkills.where((s) => s.category == r.category).firstOrNull;
      if (skill == null) continue;
      final key = skill.skillKey;
      if (key == null) continue;
      await repo.setPlacementLevel(
        studentId: _studentId,
        skillKey: key,
        tier: r.level.tier,
      );
    }
    ref.read(skillLevelRefreshProvider.notifier).bump();
    ref.read(analyticsRefreshProvider.notifier).bump();
    _saving = false;
    if (mounted) setState(() => _stage = _Stage.done);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Giriş Değerlendirmesi'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Kapat',
          onPressed: () =>
              lulunaGoBack(context, fallbackLocation: '/student'),
        ),
      ),
      body: SafeArea(
        child: switch (_stage) {
          _Stage.intro => _intro(context),
          _Stage.prerequisites => _prerequisites(context),
          _Stage.notSuitable => _notSuitable(context),
          _Stage.observation => _observation(context),
          _Stage.running => _running(context),
          _Stage.done => _done(context),
        },
      ),
    );
  }

  Widget _page(List<Widget> children) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: children,
      );

  Widget _intro(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _page([
      Text('Yetişkinle birlikte yapın',
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const Text(
        'Bu kısa değerlendirme çocuğun her alanda nereden başlayacağını '
        'belirler. Yaşa değil, her beceride yapabildiklerine bakılır.',
      ),
      const SizedBox(height: 12),
      const _Bullet('Her alanda önce kolay sorular gelir. Doğru giderse '
          'zorlaşır.'),
      const _Bullet('İpucu ve "doğru/yanlış" geri bildirimi yoktur. Bu bir '
          'sınav değil, başlangıç noktasıdır.'),
      const _Bullet('Soruları okuyabilirsiniz ama cevabı göstermeyin.'),
      const _Bullet('Çocuk yorulursa "Bu alanı atla" ya da kapatıp sonra '
          'devam edin.'),
      const _Bullet('İki bölüm var: önce siz MEB değerlendirme formundaki '
          '14 hedefi gözleminize göre işaretlersiniz, sonra çocuk tablette '
          '8 alanda soru çözer.'),
      const _Bullet('Toplam 10–15 dakika sürer.'),
      const SizedBox(height: 12),
      Text(
        'MEB destek eğitim programındaki "öğretim öncesi değerlendirme" '
        'adımına karşılık gelir. Sonuç BEP\'teki eğitsel performans '
        'bilgisine kaynak olur; öğretmen seviyeleri her zaman değiştirebilir.',
        style: text.bodySmall?.copyWith(color: LulunaColors.onSurfaceVariant),
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: () => setState(() => _stage = _Stage.prerequisites),
        child: const Text('Başla'),
      ),
    ]);
  }

  Widget _prerequisites(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final allAnswered = !_prereq.contains(null);
    return _page([
      Text('Önce birkaç soru (yetişkin için)',
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text('Uygulamanın bu çocuğa uygun olup olmadığını anlamak için.'),
      const SizedBox(height: 16),
      for (var i = 0; i < placementPrerequisites.length; i++) ...[
        Text(placementPrerequisites[i],
            style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(
          children: [
            ChoiceChip(
              label: const Text('Evet'),
              selected: _prereq[i] == true,
              onSelected: (_) => setState(() => _prereq[i] = true),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Hayır'),
              selected: _prereq[i] == false,
              onSelected: (_) => setState(() => _prereq[i] = false),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
      FilledButton(
        onPressed: !allAnswered
            ? null
            : () async {
                await _savePrereq();
                if (!mounted) return;
                setState(() => _stage = _prereq.contains(false)
                    ? _Stage.notSuitable
                    : _Stage.observation);
              },
        child: const Text('Devam'),
      ),
    ]);
  }

  Widget _notSuitable(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _page([
      Text('Uygulama şu an uygun olmayabilir',
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const Text(
        'İşaretlediğiniz ön koşullardan en az biri henüz yok. LuLuna, ekrana '
        'dokunarak seçim yapabilen ve kısa süre etkinliğe katılabilen '
        'çocuklar için tasarlandı. Bu becerileri öğretmeniyle çalışmak daha '
        'doğru olur.',
      ),
      const SizedBox(height: 24),
      OutlinedButton(
        onPressed: () => lulunaGoBack(context, fallbackLocation: '/student'),
        child: const Text('Kapat'),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => setState(() => _stage = _Stage.observation),
        child: const Text('Öğretmenle birlikte yine de dene'),
      ),
    ]);
  }

  Future<void> _saveObservations() async {
    final now = DateTime.now();
    final repo = ref.read(activityAttemptRepositoryProvider);
    for (final e in _obs.entries) {
      await repo.append(ActivityAttempt(
        id: 'plc_obs_${e.key}_${now.millisecondsSinceEpoch}',
        studentId: _studentId,
        skill: 'observation',
        category: observationCategory,
        difficulty: '',
        questionId: '$observationQuestionPrefix${e.key}',
        givenAnswer: e.value.name,
        correct: e.value == ObservationAnswer.does,
        attemptedAt: now,
      ));
    }
  }

  Widget _observation(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final allAnswered = _obs.length == observationItems.length;
    return _page([
      Text('Gözlem (yetişkin cevaplar)',
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text(
        'Bu maddeler, MEB\'in RAM\'larda kullandığı Otizm Spektrum Bozukluğu '
        'Eğitsel Değerlendirme Formu\'ndaki hedeflerdir. Tabletle '
        'ölçülemedikleri için günlük hayatta gördüğünüze göre işaretleyin. '
        'Formda yalnızca yardımsız yapılan beceri "+" sayılır.',
      ),
      const SizedBox(height: 16),
      for (final item in observationItems) ...[
        Text(item.text,
            style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final a in ObservationAnswer.values)
              ChoiceChip(
                label: Text(a.label),
                selected: _obs[item.id] == a,
                onSelected: (_) => setState(() => _obs[item.id] = a),
              ),
          ],
        ),
        const SizedBox(height: 14),
      ],
      FilledButton(
        onPressed: !allAnswered
            ? null
            : () async {
                await _saveObservations();
                await _start();
              },
        child: Text(allAnswered
            ? 'Devam: çocukla sorular'
            : 'Tüm maddeleri işaretleyin '
                '(${_obs.length}/${observationItems.length})'),
      ),
    ]);
  }

  Widget _running(BuildContext context) {
    final q = _current;
    final text = Theme.of(context).textTheme;
    if (q == null) return const Center(child: CircularProgressIndicator());
    final skill = placementSkills[_skillIndex];
    final image = q.imageUrl;
    return _page([
      Text(
        'Alan ${_skillIndex + 1} / ${placementSkills.length} · ${skill.title}',
        style: text.labelLarge?.copyWith(color: LulunaColors.onSurfaceVariant),
      ),
      const SizedBox(height: 4),
      LinearProgressIndicator(
        value: (_skillIndex + 1) / placementSkills.length,
      ),
      const SizedBox(height: 20),
      if (q.instruction.isNotEmpty)
        Text(q.instruction,
            style: text.bodyLarge?.copyWith(
                color: LulunaColors.onSurfaceVariant)),
      const SizedBox(height: 6),
      Text(q.questionText,
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 16),
      if (image != null && image.startsWith('assets/'))
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Image.asset(
              image,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      const SizedBox(height: 16),
      for (final c in q.choices) ...[
        SizedBox(
          height: 64,
          child: OutlinedButton(
            onPressed: () => _answer(c),
            style: OutlinedButton.styleFrom(
              textStyle: text.titleLarge,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(c),
          ),
        ),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () => _answer(''),
              child: const Text('Bilmiyor / cevap yok'),
            ),
          ),
          Expanded(
            child: TextButton(
              onPressed: _skipSkill,
              child: const Text('Bu alanı atla'),
            ),
          ),
        ],
      ),
    ]);
  }

  Widget _done(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _page([
      Text('Başlangıç noktaları hazır',
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text(
        'İçerikler bu düzeylere göre açıldı. Üst düzeyler çocuk ilerledikçe '
        'ya da öğretmen onayıyla açılır.',
      ),
      const SizedBox(height: 16),
      if (_results.isEmpty)
        const Text('Hiç alan tamamlanmadı; seviyeler değişmedi.'),
      for (final r in _results) _ResultTile(result: r),
      if (observationPriorities(_obs).isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('Öncelikli çalışılacaklar (gözleme göre)',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final item in observationPriorities(_obs)) ObservationTile(
          item: item,
          answer: _obs[item.id]!,
        ),
      ],
      const SizedBox(height: 24),
      FilledButton(
        onPressed: () => context.go('/student'),
        child: const Text('Bitti'),
      ),
    ]);
  }
}

/// Gözlem maddesi ve önerilen MEB bölümü.
class ObservationTile extends StatelessWidget {
  const ObservationTile({super.key, required this.item, required this.answer});
  final ObservationItem item;
  final ObservationAnswer answer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${item.text} — ${answer.label}',
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          Text('MEB: ${item.meb.label}',
              style: text.bodySmall
                  ?.copyWith(color: LulunaColors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('•  '),
            Expanded(child: Text(text)),
          ],
        ),
      );
}

/// Sonuç satırı; öğretmen panelinde de kullanılır.
class PlacementResultTile extends StatelessWidget {
  const PlacementResultTile({super.key, required this.result});
  final PlacementSkillResult result;

  @override
  Widget build(BuildContext context) => _ResultTile(result: result);
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.result});
  final PlacementSkillResult result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final skill = placementSkills.firstWhere(
      (s) => s.category == result.category,
      orElse: () => placementSkills.first,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(skill.title,
                    style: text.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              Text(result.level.label,
                  style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: LulunaColors.primary)),
            ],
          ),
          Text(result.level.description, style: text.bodyMedium),
          Text('Sonuç: ${result.detail}', style: text.bodySmall),
          if (skill.meb != null)
            Text('MEB: ${skill.meb!.label}',
                style: text.bodySmall
                    ?.copyWith(color: LulunaColors.onSurfaceVariant)),
        ],
      ),
    );
  }
}
