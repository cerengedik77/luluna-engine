import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/models/student_profile.dart';
import '../../../data/providers.dart';
import '../../assignments/domain/assignment_models.dart';
import '../../assignments/domain/homework_catalog.dart';
import '../../assignments/presentation/assignment_providers.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../domain/indicators.dart';
import '../domain/session_planner.dart';
import '../domain/skill_phase.dart';
import '../domain/validation.dart';
import 'engine_providers.dart';

/// Öğretmen paneli: gelişim göstergeleri + sonraki seans önerisi.
class TeacherEngineSection extends ConsumerWidget {
  const TeacherEngineSection({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  final String studentId;
  final String studentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final indicators = ref.watch(engineIndicatorsProvider(studentId));
    final plan = ref.watch(sessionPlanProvider(studentId));
    final phases = ref.watch(skillPhasesProvider(studentId));
    final validation = ref.watch(validationProvider(studentId));
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(text, 'Beceri Aşamaları',
            'Edinim → akıcılık → kalıcılık → genelleme'),
        _Panel(child: _PhaseList(phases: phases)),
        const SizedBox(height: 24),
        _title(text, 'Sonraki Seans Önerisi',
            'Motor önerir; siz karar verirsiniz.'),
        _Panel(
          child: _PlanView(
            plan: plan,
            studentId: studentId,
            studentName: studentName,
          ),
        ),
        const SizedBox(height: 24),
        _title(text, 'Gelişim Göstergeleri',
            'Son ${indicators.windowDays} gün · eğitsel gözlem, tanı değildir'),
        _Panel(child: _IndicatorList(indicators: indicators)),
        const SizedBox(height: 24),
        _title(text, 'Motor Doğrulaması',
            'Motorun tespitini onaylayın ya da düzeltin.'),
        _Panel(
          child: _ValidationView(
            summary: validation,
            studentId: studentId,
          ),
        ),
        const SizedBox(height: 24),
        _title(text, 'İpucu Bekleme Süresi',
            'Bu sürede cevap gelmezse doğru şık işaretlenir (bu cihaz).'),
        const _Panel(child: _HintDelayPicker()),
      ],
    );
  }

  Widget _title(TextTheme text, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: text.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: LulunaColors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: text.bodyMedium?.copyWith(
              fontSize: 15,
              color: LulunaColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LulunaColors.outlineVariant),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _IndicatorList extends StatelessWidget {
  const _IndicatorList({required this.indicators});
  final EngineIndicators indicators;

  @override
  Widget build(BuildContext context) {
    final i = indicators;
    if (i.attemptCount == 0) {
      return const Text('Henüz yeterli oyun verisi yok.');
    }
    String pct(double? v) => v == null ? '—' : '%${(v * 100).round()}';
    String sec(double? ms) =>
        ms == null
            ? '—'
            : '${(ms / 1000).toStringAsFixed(1).replaceAll('.', ',')} sn';
    String mins(double? m) => EngineFormat.duration(m);

    String? trendText;
    if (i.reactionEarlyMs != null && i.reactionLateMs != null) {
      final early = sec(i.reactionEarlyMs);
      final late = sec(i.reactionLateMs);
      if (!i.hasMeaningfulReactionTrend) {
        trendText = 'sabit';
      } else if (i.reactionLateMs! < i.reactionEarlyMs!) {
        trendText = 'hızlanıyor ($early → $late)';
      } else {
        trendText = 'yavaşlıyor ($early → $late)';
      }
    }

    final ratio = i.generalizationRatio;
    final rows = <_Row>[
      if (i.sessionCount != null)
        _Row(
          'Tablette geçen süre',
          '${mins(i.activeMinutes)} aktif · ${mins(i.idleMinutes)} duraksama',
          '${i.sessionCount} oturum (bu cihaz)',
        ),
      _Row(
        'Tepki hızı',
        sec(i.reactionMedianMs),
        trendText == null
            ? 'Cevap süresi medyanı (eğilim için en az 12 cevap)'
            : 'Eğilim: $trendText',
      ),
      _Row(
        'Yönerge takibi',
        pct(i.instructionFollowingRate),
        'İlk denemede, yönerge tekrarı olmadan doğru '
            '(${i.instructionSample} soru)',
      ),
      _Row(
        'Genelleme',
        ratio == null ? '—' : pct(ratio),
        ratio == null
            ? 'Yeni ve tanıdık örneklerde en az '
                '${EngineIndicators.minGeneralizationSample} deneme gerekiyor'
            : 'Yeni örneklerde ${pct(i.novelAccuracy)}, '
                'tanıdıklarda ${pct(i.familiarAccuracy)}',
      ),
      _Row(
        'Hata örüntüsü',
        pct(i.errorRate),
        [
          'En uzun yanlış serisi: ${i.longestErrorStreak}',
          if (i.impulsiveErrorShare != null)
            'düşünmeden verilen: ${pct(i.impulsiveErrorShare)}',
        ].join(' · '),
      ),
      if (i.focusMinutesMedian != null)
        _Row(
          'Dikkat süresi',
          mins(i.focusMinutesMedian),
          'Oturum başından ilk dağılmaya kadar (medyan)',
        ),
      if (i.sessionCount != null)
        _Row(
          'Uyaran azaltma',
          '${i.overloadEpisodes} kez',
          '${i.breaksTaken} mola alındı',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!i.hasEnoughData)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '${i.attemptCount} deneme var; göstergeler '
              '${EngineIndicators.minAttempts} denemeden sonra güvenilir olur.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: LulunaColors.onSurfaceVariant,
                  ),
            ),
          ),
        for (var k = 0; k < rows.length; k++) ...[
          if (k > 0) const Divider(height: 20),
          rows[k],
        ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, this.detail);
  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: text.bodySmall?.copyWith(
                  color: LulunaColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: text.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: LulunaColors.primary,
          ),
        ),
      ],
    );
  }
}

class _PlanView extends ConsumerWidget {
  const _PlanView({
    required this.plan,
    required this.studentId,
    required this.studentName,
  });

  final SessionPlan plan;
  final String studentId;
  final String studentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Önerilen süre: ${plan.suggestedMinutes} dk · '
          'Uyaran: ${plan.suggestedStimulus.label}',
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        if (plan.isEmpty)
          const Text('Henüz öneri yok.'),
        for (final item in plan.items) ...[
          _PlanItemTile(
            item: item,
            studentId: studentId,
            studentName: studentName,
          ),
          const SizedBox(height: 10),
        ],
        for (final note in plan.notes)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 18,
                  color: LulunaColors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(child: Text(note, style: text.bodySmall)),
              ],
            ),
          ),
      ],
    );
  }
}

class _PlanItemTile extends ConsumerStatefulWidget {
  const _PlanItemTile({
    required this.item,
    required this.studentId,
    required this.studentName,
  });

  final SessionPlanItem item;
  final String studentId;
  final String studentName;

  @override
  ConsumerState<_PlanItemTile> createState() => _PlanItemTileState();
}

class _PlanItemTileState extends ConsumerState<_PlanItemTile> {
  var _busy = false;
  var _assigned = false;

  String get _categoryTitle {
    for (final c in HomeworkCatalog.categoriesFor(widget.item.area)) {
      if (c.id == widget.item.category) return c.title;
    }
    return widget.item.category;
  }

  bool get _assignable =>
      HomeworkCatalog.isQuestionSession(widget.item.area) &&
      HomeworkCatalog.categoriesFor(widget.item.area)
          .any((c) => c.id == widget.item.category);

  Future<void> _assign() async {
    setState(() => _busy = true);
    final item = widget.item;
    final teacherId = ref.read(authStateProvider)?.userId ?? 'demo-teacher-1';
    final assignment = HomeworkAssignment(
      id: _newId(),
      teacherId: teacherId,
      title: '${item.goal.label}: $_categoryTitle',
      skill: item.area,
      category: item.category,
      difficulty: item.difficulty,
      questionCount: 10,
      studentIds: [widget.studentId],
      createdAt: DateTime.now(),
    );
    await ref.read(assignmentRepositoryProvider).upsert(assignment);
    await ref.read(assignmentCloudSyncProvider).push(assignment);
    ref.read(assignmentRefreshProvider.notifier).bump();
    await notifyHomeworkAssigned(read: ref.read, assignment: assignment);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _assigned = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${widget.studentName} için ödev atandı')),
    );
  }

  static String _newId() {
    final r = Random.secure();
    String h(int n) =>
        List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    return '${h(8)}-${h(4)}-4${h(3)}-'
        '${(8 + r.nextInt(4)).toRadixString(16)}${h(3)}-${h(12)}';
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LulunaColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item.goal.label} · $_categoryTitle · ${item.difficulty.label}',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(item.reason, style: text.bodySmall),
            if (_assignable) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _busy || _assigned ? null : _assign,
                  icon: Icon(
                    _assigned ? Icons.check : Icons.assignment_outlined,
                    size: 18,
                  ),
                  label: Text(_assigned ? 'Atandı' : 'Ödev Olarak Ata'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Göstergelerdeki süreleri okunur biçimde yazar.
abstract final class EngineFormat {
  /// Dakika cinsinden süreyi yazar; bir dakikanın altını saniye olarak verir.
  static String duration(double? minutes) {
    if (minutes == null) return '—';
    final seconds = (minutes * 60).round();
    if (seconds < 60) return '$seconds sn';
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m >= 10 || s == 0) return '$m dk';
    return '$m dk $s sn';
  }
}

/// Alan kimliğinden okunur ad.
String engineCategoryTitle(String skill, String category) {
  final area = SkillArea.values.asNameMap()[skill];
  if (area != null) {
    for (final c in HomeworkCatalog.categoriesFor(area)) {
      if (c.id == category) return c.title;
    }
  }
  final key = SkillKeys.fromCategory(category);
  if (key != null) return SkillKeys.label(key);
  return category;
}

class _PhaseList extends StatelessWidget {
  const _PhaseList({required this.phases});
  final List<SkillPhaseStatus> phases;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (phases.isEmpty) {
      return const Text('Henüz oyun verisi yok.');
    }
    final shown = phases.take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var k = 0; k < shown.length; k++) ...[
          if (k > 0) const Divider(height: 24),
          _PhaseRow(status: shown[k], text: text),
        ],
      ],
    );
  }
}

class _PhaseRow extends StatelessWidget {
  const _PhaseRow({required this.status, required this.text});
  final SkillPhaseStatus status;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    final s = status;
    final reached = s.completed ? 4 : s.phase.index + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                engineCategoryTitle(s.skill, s.category),
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              s.completed ? 'Tamamlandı' : s.phase.label,
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: LulunaColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: i < reached
                        ? LulunaColors.primary
                        : LulunaColors.outlineVariant,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          s.progress,
          style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          s.nextStep,
          style: text.bodySmall?.copyWith(color: LulunaColors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _ValidationView extends ConsumerWidget {
  const _ValidationView({required this.summary, required this.studentId});
  final ValidationSummary summary;
  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final agreement = summary.agreement;
    final pending = summary.unlabeled.take(3).toList();
    String two(int v) => v.toString().padLeft(2, '0');
    String when(DateTime d) =>
        '${two(d.day)}.${two(d.month)} ${two(d.hour)}:${two(d.minute)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          agreement == null
              ? 'Henüz etiketlenmiş oturum yok.'
              : 'Motor–öğretmen uyumu: %${(agreement * 100).round()} '
                  '(${summary.labeled.length} oturum)',
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        if (summary.verdicts.isEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Bu cihazda tamamlanmış oturum yok.',
            style: text.bodySmall?.copyWith(
              color: LulunaColors.onSurfaceVariant,
            ),
          ),
        ],
        for (final v in pending) ...[
          const SizedBox(height: 12),
          Text(
            '${when(v.start)} · ${engineCategoryTitle('', v.category)}',
            style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            v.overload
                ? 'Motor: yüklenme yaşandı, uyaran azaltıldı. Doğru mu?'
                : 'Motor: yüklenme yaşanmadı. Doğru mu?',
            style: text.bodySmall,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              OutlinedButton(
                onPressed: () => ref
                    .read(liveEngineProvider.notifier)
                    .labelSession(
                      studentId: studentId,
                      sessionId: v.sessionId,
                      agrees: true,
                    ),
                child: const Text('Doğru'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => ref
                    .read(liveEngineProvider.notifier)
                    .labelSession(
                      studentId: studentId,
                      sessionId: v.sessionId,
                      agrees: false,
                    ),
                child: const Text('Yanlış'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _HintDelayPicker extends ConsumerWidget {
  const _HintDelayPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(educationAccessibilityProvider);
    final notifier = ref.read(educationAccessibilityProvider.notifier);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final seconds in AccessibilitySettings.hintDelayOptions)
          ChoiceChip(
            label: Text(seconds == 0 ? 'Kapalı' : '$seconds sn'),
            selected: settings.hintDelaySeconds == seconds,
            onSelected: (_) => notifier.update(
              settings.copyWith(hintDelaySeconds: seconds),
            ),
          ),
      ],
    );
  }
}
