import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../domain/analytics_models.dart';
import 'analytics_providers.dart';

/// Ortak rapor bottom sheet (öğretmen + veli).
Future<void> showLuLunaAnalyticsReportSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String studentId,
  required String name,
  required StudentAnalytics analytics,
  bool forParent = false,
}) async {
  final range = dateRangeForPreset(ref.read(reportDatePresetProvider));
  final report = ref.read(analyticsServiceProvider).report(
        studentId: studentId,
        studentName: name,
        analytics: analytics,
        from: range.from,
        to: range.to,
      );
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _StudentReportSheet(
        report: report,
        title: forParent ? 'Çocuk Raporu' : 'Öğrenci Raporu',
        onSharePdf: () async {
          try {
            final bytes = await ref
                .read(reportExportServiceProvider)
                .exportStudentReportPdf(report);
            if (!ctx.mounted) return;
            Navigator.pop(ctx);
            await _sharePdf(
              bytes,
              name,
              subject: forParent
                  ? 'LuLuna Çocuk Raporu'
                  : 'LuLuna Öğrenci Raporu',
            );
          } catch (e) {
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              showLulunaSnack(
                context,
                message: 'PDF paylaşılamadı: $e',
                icon: Icons.error_outline_rounded,
                isError: true,
              );
            }
          }
        },
      );
    },
  );
}

class TeacherReportsScreen extends ConsumerWidget {
  const TeacherReportsScreen({
    super.key,
    this.forParent = false,
  });

  /// Veli paneli: aynı rapor UI, çocuğun verisi.
  final bool forParent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = forParent
        ? ref.watch(parentAnalyticsOverviewProvider)
        : ref.watch(teacherAnalyticsOverviewProvider);
    final preset = ref.watch(reportDatePresetProvider);
    final textTheme = Theme.of(context).textTheme;
    final homeRoute = forParent ? '/parent' : '/teacher';
    final emptyHint = forParent
        ? 'Çocuğun etkinlik çözdükçe burada özet görünür.'
        : 'Öğrenciler etkinlik çözdükçe burada özet görünür.';

    return EducationChromeScaffold(
      title: forParent ? 'İlerleme' : 'Raporlar',
      pinHeader: false,
      onBack: () => context.go(homeRoute),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Text(
            forParent ? 'Çocuk Performansı' : 'Öğrenci Performansı',
            style: textTheme.titleLarge?.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: LulunaColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            forParent
                ? 'Doğru, yanlış, hatalar ve PDF rapor.'
                : 'Doğru, yanlış ve beceri özeti.',
            style: textTheme.bodyMedium?.copyWith(
              color: LulunaColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in ReportDatePreset.values)
                _DateChip(
                  label: _presetLabel(p),
                  selected: preset == p,
                  onTap: () =>
                      ref.read(reportDatePresetProvider.notifier).set(p),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (overview.isEmpty)
            _EmptyReports(message: emptyHint)
          else
            for (final row in overview) ...[
              _StudentReportCard(
                row: row,
                detailLabel: forParent ? 'Hatalar' : 'Detay',
                detailIcon: forParent
                    ? Icons.list_alt_outlined
                    : Icons.person_outline_rounded,
                onDetail: () => context.push(
                  forParent
                      ? '/parent/child/${row.id}'
                      : '/teacher/student/${row.id}',
                ),
                onCreateReport: () => showLuLunaAnalyticsReportSheet(
                  context: context,
                  ref: ref,
                  studentId: row.id,
                  name: row.name,
                  analytics: row.analytics,
                  forParent: forParent,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  String _presetLabel(ReportDatePreset p) => switch (p) {
        ReportDatePreset.days7 => '7 gün',
        ReportDatePreset.days30 => '30 gün',
        ReportDatePreset.days90 => '90 gün',
        ReportDatePreset.all => 'Tümü',
      };
}

class _StudentReportSheet extends StatelessWidget {
  const _StudentReportSheet({
    required this.report,
    required this.onSharePdf,
    this.title = 'Öğrenci Raporu',
  });

  final StudentReport report;
  final VoidCallback onSharePdf;
  final String title;

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.'
      '${d.month.toString().padLeft(2, '0')}.'
      '${d.year}';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: LulunaColors.outlineVariant.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                report.studentName,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: LulunaColors.button,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${_date(report.dateRangeStart)} – ${_date(report.dateRangeEnd)}',
                style: textTheme.bodySmall?.copyWith(
                  color: LulunaColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.48,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Özet',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _ReportTable(
                        headers: const ['Alan', 'Değer'],
                        rows: [
                          ['Etkinlik', '${report.completedActivities}'],
                          ['Doğru', '${report.correctCount}'],
                          ['Yanlış', '${report.wrongCount}'],
                          [
                            'Başarı',
                            '%${(report.successRate * 100).round()}',
                          ],
                          [
                            'Hata oranı',
                            '%${(report.errorRate * 100).round()}',
                          ],
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Beceri tablosu',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (report.skillScores.isEmpty)
                        Text(
                          'Beceri verisi yok.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: LulunaColors.onSurfaceVariant,
                          ),
                        )
                      else
                        _ReportTable(
                          headers: const [
                            'Beceri',
                            'Doğru',
                            'Yanlış',
                            'Başarı',
                          ],
                          rows: [
                            for (final s in report.skillScores)
                              [
                                s.label,
                                '${s.correct}',
                                '${s.wrong}',
                                '%${(s.successRate * 100).round()}',
                              ],
                          ],
                          flex: const [2.4, 1, 1, 1],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              LulunaPrimaryButton(
                label: 'PDF Paylaş',
                icon: Icons.picture_as_pdf_outlined,
                onPressed: onSharePdf,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportTable extends StatelessWidget {
  const _ReportTable({
    required this.headers,
    required this.rows,
    this.flex,
  });

  final List<String> headers;
  final List<List<String>> rows;
  final List<double>? flex;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final weights = flex ?? List<double>.filled(headers.length, 1);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: LulunaColors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          children: [
            ColoredBox(
              color: const Color(0xFFD8E2FF),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Row(
                  children: [
                    for (var i = 0; i < headers.length; i++)
                      Expanded(
                        flex: (weights[i] * 10).round(),
                        child: Text(
                          headers[i],
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: LulunaColors.button,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            for (var r = 0; r < rows.length; r++) ...[
              if (r > 0)
                Divider(
                  height: 1,
                  color: LulunaColors.outlineVariant.withValues(alpha: 0.35),
                ),
              ColoredBox(
                color: r.isEven ? Colors.white : const Color(0xFFF7F8FF),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < rows[r].length; i++)
                        Expanded(
                          flex: (weights[i] * 10).round(),
                          child: Text(
                            rows[r][i],
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: i == 0
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: LulunaColors.onSurface,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyReports extends StatelessWidget {
  const _EmptyReports({
    this.message = 'Öğrenciler etkinlik çözdükçe burada özet görünür.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const EducationModuleIcon(
            icon: Icons.insights_outlined,
            size: 72,
            background: Color(0xFFD8E2FF),
            foreground: LulunaColors.button,
            radius: 20,
          ),
          const SizedBox(height: 16),
          Text(
            'Henüz veri yok',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: LulunaColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFD8E2FF) : Colors.white.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? LulunaColors.button.withValues(alpha: 0.35)
                  : LulunaColors.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: selected
                  ? LulunaColors.button
                  : LulunaColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentReportCard extends StatelessWidget {
  const _StudentReportCard({
    required this.row,
    required this.onDetail,
    required this.onCreateReport,
    this.detailLabel = 'Detay',
    this.detailIcon = Icons.person_outline_rounded,
  });

  final ({String id, String name, StudentAnalytics analytics}) row;
  final VoidCallback onDetail;
  final VoidCallback onCreateReport;
  final String detailLabel;
  final IconData detailIcon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final analytics = row.analytics;
    final correct = analytics.attempts.where((e) => e.correct).length;
    final wrong = analytics.attempts.where((e) => !e.correct).length;
    final rate = analytics.attempts.isEmpty
        ? null
        : (analytics.successRate * 100).round();
    final skills = analytics.bySkillKey.isNotEmpty
        ? analytics.bySkillKey
        : analytics.byCategory;
    final initial = row.name.trim().isEmpty
        ? '?'
        : row.name.trim()[0].toUpperCase();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: LulunaColors.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD8E2FF),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    initial,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: LulunaColors.button,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    row.name,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8E2FF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    rate == null ? '—' : '%$rate',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: LulunaColors.button,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatTag(
                  label: '${analytics.completedActivities} etkinlik',
                ),
                _StatTag(label: '$correct doğru'),
                _StatTag(label: '$wrong yanlış'),
              ],
            ),
            if (analytics.byUnifiedArea.any((c) => c.attempts > 0)) ...[
              const SizedBox(height: 16),
              Text(
                'Öğrenme alanları',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: LulunaColors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in analytics.byUnifiedArea.where(
                    (e) => e.attempts > 0,
                  ))
                    _AreaChip(
                      label:
                          '${c.label} ${(c.successRate * 100).round()}%',
                    ),
                ],
              ),
            ],
            if (skills.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Beceri özeti',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: LulunaColors.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              for (final c in skills.take(5)) ...[
                _SkillBar(perf: c),
                const SizedBox(height: 10),
              ],
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _CardAction(
                    label: detailLabel,
                    icon: detailIcon,
                    filled: false,
                    onTap: onDetail,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CardAction(
                    label: 'Rapor',
                    icon: Icons.description_outlined,
                    filled: true,
                    onTap: onCreateReport,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTag extends StatelessWidget {
  const _StatTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F3FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: LulunaColors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _AreaChip extends StatelessWidget {
  const _AreaChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFD8E2FF).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: LulunaColors.button,
        ),
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.filled,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final bg = filled ? LulunaColors.button : const Color(0xFFF0F3FF);
    final fg = filled ? Colors.white : LulunaColors.button;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkillBar extends StatelessWidget {
  const _SkillBar({required this.perf});

  final CategoryPerformance perf;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final pct = (perf.successRate * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                perf.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: LulunaColors.onSurface,
                ),
              ),
            ),
            Text(
              '%$pct',
              style: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: LulunaColors.button,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${perf.correct} doğru · ${perf.wrong} yanlış',
          style: textTheme.bodySmall?.copyWith(
            color: LulunaColors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: perf.successRate.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: const Color(0xFFF0F3FF),
            color: LulunaColors.button,
          ),
        ),
      ],
    );
  }
}

/// Öğrenci detayında kullanılan progress satırı.
class AnalyticsSkillBars extends StatelessWidget {
  const AnalyticsSkillBars({super.key, required this.items});

  final List<CategoryPerformance> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text(
        'Henüz performans verisi yok.',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: LulunaColors.onSurfaceVariant,
            ),
      );
    }
    return Column(
      children: [
        for (final c in items) ...[
          _SkillBar(perf: c),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

Future<void> _sharePdf(
  Uint8List bytes,
  String studentName, {
  String subject = 'LuLuna Öğrenci Raporu',
}) async {
  final safe = studentName.replaceAll(RegExp(r'[^\w-]+'), '_');
  final fileName = 'luluna_rapor_$safe.pdf';
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          bytes,
          mimeType: 'application/pdf',
          name: fileName,
        ),
      ],
      subject: subject,
      fileNameOverrides: [fileName],
    ),
  );
}
