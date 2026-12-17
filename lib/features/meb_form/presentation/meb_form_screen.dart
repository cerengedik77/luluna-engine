import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme.dart';
import '../../engine/presentation/engine_providers.dart';
import '../data/meb_mark_store.dart';
import '../data/meb_reports.dart';
import '../domain/meb_form_engine.dart';
import '../domain/meb_form_models.dart';
import '../domain/meb_osb_form.dart';
import 'meb_form_providers.dart';
import '../../notifications/presentation/notification_providers.dart';

/// MEB OSB Destek Eğitim Programı Eğitsel Değerlendirme Formu.
///
/// RAM'ın kullandığı formun yapısı: modül → bölüm → hedef, ölçüt, "+/−".
/// Tabletle ölçülen hedefler uygulama verisinden kendiliğinden işaretlenir;
/// diğerlerini öğretmen işaretler. Raporlar bu sonuçlardan üretilir.
class MebFormScreen extends ConsumerWidget {
  const MebFormScreen({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  final String studentId;
  final String studentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(mebFormResultsProvider(studentId));
    final rounds = ref.watch(mebRoundsProvider(studentId));
    final text = Theme.of(context).textTheme;
    final byCode = {for (final r in results) r.goal.code: r};
    final plus = results.where((r) => r.mark == MebMark.plus).length;
    final minus = results.where((r) => r.mark == MebMark.minus).length;
    final modules = MebFormEngine.suggestedModules(results);

    return Scaffold(
      appBar: AppBar(title: const Text('MEB Değerlendirme Formu')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(studentName,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'RAM\'ların kullandığı OSB Eğitsel Değerlendirme Formu. Tabletteki '
            'etkinliklerle ölçülen hedefler kendiliğinden "+/−" alır; '
            'diğerlerini siz işaretlersiniz.',
            style: text.bodySmall
                ?.copyWith(color: LulunaColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Stat('Değerlendirilen', '${plus + minus}/$mebOsbFormGoalCount'),
              _Stat('Yapıyor (+)', '$plus'),
              _Stat('Henüz (−)', '$minus'),
              _Stat('Kayıtlı tur', '${rounds.length}/5'),
            ],
          ),
          const SizedBox(height: 12),
          _RamRenewalTile(studentId: studentId, studentName: studentName),
          const SizedBox(height: 12),
          Text('Önerilen modüller',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            modules.isEmpty
                ? 'Henüz öneri yok (değerlendirilmiş "−" hedef yok).'
                : modules.map((m) => '${m.no}. ${m.name}').join(' · '),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('RAM için Performans Özeti'),
                onPressed: () async {
                  final bytes = await buildRamReportPdf(
                    studentName: studentName,
                    results: results,
                    rounds: rounds,
                  );
                  await _share(bytes, 'ram_performans_ozeti', studentName);
                },
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.timeline_outlined),
                label: const Text('Dönem Sonu Gelişim Raporu'),
                onPressed: () async {
                  final bytes = await buildDevelopmentReportPdf(
                    studentName: studentName,
                    trials: ref.read(trialsProvider(studentId)),
                    results: results,
                  );
                  await _share(bytes, 'gelisim_raporu', studentName);
                },
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.save_outlined),
                label: Text('${rounds.length + 1}. Değerlendirmeyi Kaydet'),
                onPressed: () async {
                  await ref.read(mebMarkStoreProvider).addRound(
                        studentId,
                        MebRound(
                          DateTime.now(),
                          {
                            for (final r in results)
                              if (r.mark != null) r.goal.code: r.mark!,
                          },
                          [for (final m in modules) m.no],
                        ),
                      );
                  ref.read(mebFormRefreshProvider.notifier).bump();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Değerlendirme turu kaydedildi.'),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(mebPromptLegend,
              style: text.bodySmall
                  ?.copyWith(color: LulunaColors.onSurfaceVariant)),
          const SizedBox(height: 12),
          for (final m in mebOsbForm)
            _ModuleTile(
              module: m,
              byCode: byCode,
              studentId: studentId,
            ),
        ],
      ),
    );
  }

  Future<void> _share(Uint8List bytes, String kind, String name) async {
    final safe = name.replaceAll(RegExp(r'[^\w-]+'), '_');
    final fileName = 'luluna_${kind}_$safe.pdf';
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes, mimeType: 'application/pdf', name: fileName),
        ],
        fileNameOverrides: [fileName],
        subject: 'LuLuna · $name',
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LulunaColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          Text(label, style: text.bodySmall),
        ],
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.module,
    required this.byCode,
    required this.studentId,
  });

  final MebModule module;
  final Map<String, MebGoalResult> byCode;
  final String studentId;

  @override
  Widget build(BuildContext context) {
    final goals = module.goals.toList();
    final plus = goals.where((g) => byCode[g.code]?.mark == MebMark.plus);
    final minus = goals.where((g) => byCode[g.code]?.mark == MebMark.minus);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        title: Text('${module.no}. ${module.name}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          '${goals.length} hedef · + ${plus.length} · − ${minus.length}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          for (final s in module.sections) ...[
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 4),
              child: Text(
                s.name,
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: LulunaColors.primary),
              ),
            ),
            for (final g in s.goals)
              _GoalRow(result: byCode[g.code]!, studentId: studentId),
          ],
        ],
      ),
    );
  }
}

class _GoalRow extends ConsumerWidget {
  const _GoalRow({required this.result, required this.studentId});
  final MebGoalResult result;
  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final g = result.goal;
    final teacherMark = result.source == MebMarkSource.teacher
        ? result.mark
        : null;
    final measured = categoriesForGoal(g.code).isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 46,
                child: Text(g.code,
                    style: text.bodySmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              Expanded(
                child: Text(
                  g.resmi ? g.text : '${g.text} (özet ifade)',
                  style: text.bodyMedium,
                ),
              ),
              const SizedBox(width: 8),
              _MarkBadge(result.mark),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 46, top: 2),
            child: Text(
              'Ölçüt ${g.criterion.label} · '
              '${result.source?.label ?? (measured ? 'Tablet' : 'Gözlem')}: '
              '${result.evidence}',
              style: text.bodySmall
                  ?.copyWith(color: LulunaColors.onSurfaceVariant),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: Wrap(
              spacing: 6,
              children: [
                for (final m in MebMark.values)
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(m.symbol),
                    selected: teacherMark == m,
                    onSelected: (_) => _set(ref, m),
                  ),
                if (teacherMark != null)
                  TextButton(
                    onPressed: () => _set(ref, null),
                    child: Text(measured
                        ? 'Uygulama verisine dön'
                        : 'İşareti kaldır'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _set(WidgetRef ref, MebMark? mark) async {
    HapticFeedback.selectionClick();
    await ref
        .read(mebMarkStoreProvider)
        .setTeacherMark(studentId, result.goal.code, mark);
    ref.read(mebFormRefreshProvider.notifier).bump();
  }
}

class _MarkBadge extends StatelessWidget {
  const _MarkBadge(this.mark);
  final MebMark? mark;

  @override
  Widget build(BuildContext context) {
    final color = switch (mark) {
      MebMark.plus => const Color(0xFF16A34A),
      MebMark.minus => const Color(0xFFDC2626),
      null => LulunaColors.outlineVariant,
    };
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Text(
        mark?.symbol ?? '·',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ),
    );
  }
}


/// RAM raporu bitiş tarihi ve yenileme hatırlatması.
class _RamRenewalTile extends ConsumerWidget {
  const _RamRenewalTile({required this.studentId, required this.studentName});
  final String studentId;
  final String studentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(mebFormRefreshProvider);
    final end = ref.watch(mebMarkStoreProvider).ramReportEnd(studentId);
    final days = end?.difference(DateTime.now()).inDays;
    final warn = days != null && days <= 30;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: warn ? const Color(0xFFFFF7ED) : null,
        border: Border.all(
          color: warn ? const Color(0xFFEA580C) : LulunaColors.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_note_outlined),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              end == null
                  ? 'RAM raporu bitiş tarihi girilmedi. Girerseniz bitişten '
                      '15 gün önce hatırlatılır.'
                  : days! < 0
                      ? 'RAM raporunun süresi ${mebDate(end)} tarihinde doldu.'
                      : 'RAM raporu ${mebDate(end)} tarihinde bitiyor '
                          '($days gün). Yeniden inceleme formu 15 gün önce '
                          'gönderilmeli.',
            ),
          ),
          TextButton(
            onPressed: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate: end ?? DateTime(now.year, now.month + 6, now.day),
                firstDate: DateTime(now.year - 1),
                lastDate: DateTime(now.year + 3),
                helpText: 'RAM raporu bitiş tarihi',
              );
              if (picked == null) return;
              await ref
                  .read(mebMarkStoreProvider)
                  .setRamReportEnd(studentId, picked);
              await ref
                  .read(homeworkNotificationCoordinatorProvider)
                  .scheduleRamRenewal(
                    studentId: studentId,
                    studentName: studentName,
                    reportEnd: picked,
                  );
              ref.read(mebFormRefreshProvider.notifier).bump();
            },
            child: Text(end == null ? 'Tarih gir' : 'Değiştir'),
          ),
        ],
      ),
    );
  }
}
