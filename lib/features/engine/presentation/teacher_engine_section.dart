import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme.dart';
import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/models/student_profile.dart';
import '../../../data/providers.dart';
import '../../analytics/domain/analytics_service.dart';
import '../../assignments/domain/assignment_models.dart';
import '../../assignments/domain/homework_catalog.dart';
import '../../assignments/presentation/assignment_providers.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../../meb_form/domain/meb_form_engine.dart';
import '../../meb_form/domain/meb_form_models.dart';
import '../../meb_form/presentation/meb_form_providers.dart';
import '../../meb_form/presentation/meb_form_screen.dart';
import '../../placement/domain/placement.dart';
import '../../placement/presentation/placement_screen.dart';
import '../domain/bep_metrics.dart';
import '../domain/session_planner.dart';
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
    final plan = ref.watch(sessionPlanProvider(studentId));
    final metrics = ref.watch(goalMetricsProvider(studentId));
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MebFormCard(studentId: studentId, studentName: studentName),
        const SizedBox(height: 24),
        _title(text, 'Giriş Değerlendirmesi',
            'Başlangıç düzeyi · BEP eğitsel performans bilgisi'),
        _Panel(child: _PlacementPanel(studentId: studentId)),
        const SizedBox(height: 24),
        _title(text, 'BEP Hedefleri',
            'Son 30 gün. "Yardım": soruya süre içinde cevap gelmeyince '
                'ekranda doğru şıkkın gösterilmesi ya da sorunun tekrar '
                'dinlenmesi.'),
        _Panel(
          child: _GoalList(
            metrics: metrics,
            studentId: studentId,
          ),
        ),
        const SizedBox(height: 12),
        _MonthlyReportButton(
          studentId: studentId,
          studentName: studentName,
        ),
        const SizedBox(height: 24),
        _title(text, 'Sonraki Seans Önerisi',
            'Uygulama önerir; siz karar verirsiniz.'),
        _Panel(
          child: _PlanView(
            plan: plan,
            studentId: studentId,
            studentName: studentName,
          ),
        ),
        const SizedBox(height: 24),
        _title(text, 'İpucu Bekleme Süresi',
            'Sabit bekleme süreli öğretim: bu sürede cevap gelmezse doğru '
                'şık işaretlenir (bu cihaz).'),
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
    final saved =
        await ref.read(assignmentRepositoryProvider).upsert(assignment);
    if (saved) {
      try {
        await ref.read(assignmentCloudSyncProvider).push(assignment);
        await notifyHomeworkAssigned(read: ref.read, assignment: assignment);
      } catch (_) {
        // Bulut ve bildirim en iyi çaba; ödev cihazda kayıtlı.
      }
    }
    ref.read(assignmentRefreshProvider.notifier).bump();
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
    ref.watch(assignmentRefreshProvider);
    // Bu öğrenciye aynı ödev hâlâ açıksa "Atandı" kalır.
    final alreadyOpen = ref.watch(assignmentRepositoryProvider).hasOpenFor(
          studentId: widget.studentId,
          skillName: item.area.name,
          category: item.category,
          difficulty: item.difficulty.name,
        );
    final assigned = _assigned || alreadyOpen;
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
                  onPressed: _busy || assigned ? null : _assign,
                  icon: Icon(
                    assigned ? Icons.check : Icons.assignment_outlined,
                    size: 18,
                  ),
                  label: Text(assigned ? 'Atandı' : 'Ödev Olarak Ata'),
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
  static String date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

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
  final label = AnalyticsService.categoryLabel(category);
  if (label != category) return label;
  final key = SkillKeys.fromCategory(category);
  if (key != null) return SkillKeys.label(key);
  return category;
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


class _PlacementPanel extends ConsumerWidget {
  const _PlacementPanel({required this.studentId});
  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final results = ref.watch(placementResultsProvider(studentId));
    final observations = ref.watch(placementObservationsProvider(studentId));
    final priorities = observationPriorities(observations);
    if (results.isEmpty && observations.isEmpty) {
      return const Text(
        'Henüz yapılmadı. Çocuğun ana ekranındaki "Giriş Değerlendirmesi" '
        'kartından bir yetişkinle birlikte yapılır (yaklaşık 10 dk). Sonuca '
        'göre her alanda başlangıç seviyesi açılır.',
      );
    }
    final date = PlacementRules.lastDate(
      ref.watch(activityAttemptRepositoryProvider).forStudent(studentId),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (date != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Tarih: ${EngineFormat.date(date)}. Her alanda 2 kolay soruyla '
              'başlanır; ikisi de doğruysa 2 orta, sonra 2 zor soru gelir. '
              'Seviyeyi yukarıdaki "Beceri Seviyeleri" bölümünden '
              'değiştirebilirsiniz.',
              style: text.bodySmall
                  ?.copyWith(color: LulunaColors.onSurfaceVariant),
            ),
          ),
        for (final r in results) PlacementResultTile(result: r),
        if (priorities.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Yetişkin gözlemine göre öncelikler',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          for (final item in priorities)
            ObservationTile(item: item, answer: observations[item.id]!),
        ],
      ],
    );
  }
}

class _GoalList extends StatelessWidget {
  const _GoalList({required this.metrics, required this.studentId});
  final List<GoalMetrics> metrics;
  final String studentId;

  @override
  Widget build(BuildContext context) {
    if (metrics.isEmpty) {
      return const Text(
        'Henüz oyun verisi yok. Bir alanın ölçülmesi için bir oturumda en '
        'az 5 soru gerekir.',
      );
    }
    final shown = metrics.take(10).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var k = 0; k < shown.length; k++) ...[
          if (k > 0) const Divider(height: 28),
          _GoalRow(m: shown[k], studentId: studentId),
        ],
      ],
    );
  }
}

class _GoalRow extends ConsumerWidget {
  const _GoalRow({required this.m, required this.studentId});
  final GoalMetrics m;
  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final s = m.status;
    final reached = s.completed ? 4 : s.phase.index + 1;
    final muted =
        text.bodySmall?.copyWith(color: LulunaColors.onSurfaceVariant);
    final prompt = m.mostCommonPrompt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                engineCategoryTitle(m.skill, m.category),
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
        if (m.meb != null)
          Text('MEB: ${m.meb!.label} (öneri)', style: muted),
        for (final code in mebGoalsByCategory[m.category] ?? const <String>[])
          Text(
            'Form hedefi $code: ${mebGoalByCode[code]?.text ?? ''}',
            style: muted,
          ),
        Text('Cevap şekli: ${m.responseType.label}', style: muted),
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
        const SizedBox(height: 10),
        _Row(
          'Yardımsız doğru',
          GoalMetricsBuilder.pct(m.independentRate),
          '${m.firstTries} sorunun ilk denemesinde, hiç yardım almadan',
        ),
        const SizedBox(height: 8),
        _Row(
          'Yardımla doğru',
          GoalMetricsBuilder.pct(m.promptedRate),
          'Yardım gelince doğru buldu',
        ),
        const SizedBox(height: 8),
        _Row(
          'En çok gereken yardım',
          '',
          prompt == null
              ? 'Yardım gerekmedi'
              : '${mebPromptCode(prompt)} · ${promptPlainLabel(prompt)}',
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                'Ölçüt: ${s.criterion.acquisitionText}',
                style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            TextButton(
              onPressed: () => _editCriterion(context, ref),
              child: const Text('Değiştir'),
            ),
          ],
        ),
        Text(
          s.criterionMetAt == null
              ? 'Durum: ${s.progress}'
              : 'Ölçüte ulaştı: ${EngineFormat.date(s.criterionMetAt!)} '
                  '(${s.sessionsToCriterion} oturumda)',
          style: text.bodySmall,
        ),
        const SizedBox(height: 2),
        Text(s.nextStep, style: muted),
      ],
    );
  }

  Future<void> _editCriterion(BuildContext context, WidgetRef ref) async {
    var rate = m.status.criterion.acquisitionRate;
    var sessions = m.status.criterion.acquisitionSessions;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('BEP ölçütü'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Yardımsız doğru oranı'),
              Wrap(
                spacing: 8,
                children: [
                  for (final r in const [0.7, 0.8, 0.9, 1.0])
                    ChoiceChip(
                      label: Text('%${(r * 100).round()}'),
                      selected: (rate - r).abs() < 0.001,
                      onSelected: (_) => setLocal(() => rate = r),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Art arda oturum'),
              Wrap(
                spacing: 8,
                children: [
                  for (final n in const [2, 3, 4, 5])
                    ChoiceChip(
                      label: Text('$n'),
                      selected: sessions == n,
                      onSelected: (_) => setLocal(() => sessions = n),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    await ref
        .read(bepCriteriaStoreProvider)
        .set(studentId, m.category, rate: rate, sessions: sessions);
    ref.read(bepCriteriaRefreshProvider.notifier).bump();
  }
}

/// Aylık performans özeti: kurumların doldurduğu form alanlarına göre.
class _MonthlyReportButton extends ConsumerWidget {
  const _MonthlyReportButton({
    required this.studentId,
    required this.studentName,
  });

  final String studentId;
  final String studentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.description_outlined),
      label: const Text('Aylık Performans Özeti'),
      onPressed: () {
        final report = MonthlyReport.build(
          studentName: studentName,
          metrics: ref.read(goalMetricsProvider(studentId)),
          placement: ref.read(placementResultsProvider(studentId)),
          observations: ref.read(placementObservationsProvider(studentId)),
        );
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Aylık Performans Özeti'),
            content: SingleChildScrollView(child: SelectableText(report)),
            actions: [
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: report));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Kopyala'),
              ),
              FilledButton(
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    text: report,
                    subject: 'Aylık performans özeti — $studentName',
                  ),
                ),
                child: const Text('Paylaş'),
              ),
            ],
          ),
        );
      },
    );
  }
}

abstract final class MonthlyReport {
  static String build({
    required String studentName,
    required List<GoalMetrics> metrics,
    required List<PlacementSkillResult> placement,
    Map<String, ObservationAnswer> observations = const {},
  }) {
    final now = DateTime.now();
    final from = now.subtract(const Duration(days: 30));
    final b = StringBuffer()
      ..writeln('AYLIK PERFORMANS ÖZETİ')
      ..writeln('Öğrenci: $studentName')
      ..writeln('Dönem: ${EngineFormat.date(from)} – ${EngineFormat.date(now)}')
      ..writeln('Bilgiler, çocuğun LuLuna\'da oynadığı oyunlardan '
          'kendiliğinden toplandı.')
      ..writeln();
    if (placement.isNotEmpty) {
      b.writeln('1) BAŞLANGIÇ SEVİYELERİ (giriş değerlendirmesi)');
      for (final r in placement) {
        final skill = placementSkills.firstWhere(
          (s) => s.category == r.category,
          orElse: () => placementSkills.first,
        );
        b.writeln('• ${skill.title}: ${r.level.description}. '
            '(${r.detail})');
      }
      b.writeln();
    }
    final priorities = observationPriorities(observations);
    if (priorities.isNotEmpty) {
      b.writeln('2) AİLE GÖZLEMİNE GÖRE ÖNCELİKLER');
      for (final item in priorities) {
        b.writeln('• ${item.text} (${observations[item.id]!.label})');
      }
      b.writeln();
    }
    b.writeln('3) BU AY ÇALIŞILANLAR');
    if (metrics.isEmpty) {
      b.writeln('Bu dönemde yeterli oyun verisi yok.');
      return b.toString();
    }
    for (final m in metrics) {
      final s = m.status;
      final prompt = m.mostCommonPrompt;
      final codes = mebGoalsByCategory[m.category] ?? const <String>[];
      b
        ..writeln()
        ..writeln('▸ ${engineCategoryTitle(m.skill, m.category)}');
      for (final c in codes) {
        b.writeln('  MEB hedefi $c: ${mebGoalByCode[c]?.text ?? ''}');
      }
      b
        ..writeln('  Yardımsız doğru: '
            '${GoalMetricsBuilder.pct(m.independentRate)} '
            '(${m.firstTries} soru)')
        ..writeln('  En çok gereken yardım: '
            '${prompt == null ? 'yardım gerekmedi' : promptPlainLabel(prompt)}')
        ..writeln('  Durum: ${s.criterionMetAt != null ? 'Hedefe ulaştı '
            '(${EngineFormat.date(s.criterionMetAt!)})' : 'Çalışılıyor'}'
            ' · Hedef: ${s.criterion.acquisitionText}')
        ..writeln('  Öneri: ${s.nextStep}');
    }
    b
      ..writeln()
      ..writeln('Not: Bu özet eğitsel gözlemdir, tanı değildir.');
    return b.toString();
  }
}


/// MEB değerlendirme formu özeti ve formun/raporların girişi.
class _MebFormCard extends ConsumerWidget {
  const _MebFormCard({required this.studentId, required this.studentName});
  final String studentId;
  final String studentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final results = ref.watch(mebFormResultsProvider(studentId));
    final plus = results.where((r) => r.mark == MebMark.plus).length;
    final minus = results.where((r) => r.mark == MebMark.minus).length;
    final modules = MebFormEngine.suggestedModules(results);
    ref.watch(mebFormRefreshProvider);
    final end = ref.watch(mebMarkStoreProvider).ramReportEnd(studentId);
    final days = end?.difference(DateTime.now()).inDays;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (days != null && days <= 30)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                days < 0
                    ? 'RAM raporunun süresi doldu.'
                    : 'RAM raporunun bitmesine $days gün kaldı. Yeniden '
                        'inceleme formunu gönderin.',
                style: text.bodyMedium?.copyWith(
                  color: const Color(0xFFC2410C),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Text('MEB Değerlendirme Formu',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'RAM\'ın kullandığı OSB Eğitsel Değerlendirme Formu\'na göre: '
            '${plus + minus} hedef değerlendirildi · + $plus · − $minus',
          ),
          if (modules.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Önerilen modüller: '
              '${modules.map((m) => m.name).join(', ')}',
              style: text.bodySmall,
            ),
          ],
          const SizedBox(height: 10),
          FilledButton.icon(
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Formu Aç · RAM ve Gelişim Raporu'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => MebFormScreen(
                  studentId: studentId,
                  studentName: studentName,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
