import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/models/student_profile.dart';
import '../../../data/providers.dart';
import '../../analytics/domain/analytics_service.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../domain/assignment_models.dart';
import '../domain/homework_catalog.dart';
import 'assignment_providers.dart';

String _newHomeworkId() {
  final r = Random.secure();
  String h(int n) => List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
  return '${h(8)}-${h(4)}-4${h(3)}-${(8 + r.nextInt(4)).toRadixString(16)}${h(3)}-${h(12)}';
}

class TeacherAssignmentsScreen extends ConsumerWidget {
  const TeacherAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(teacherAssignmentsProvider);
    ref.watch(teacherCloudRefreshProvider);
    final textTheme = Theme.of(context).textTheme;

    return EducationChromeScaffold(
      title: 'Ödevler',
      pinHeader: false,
      onBack: () => context.go('/teacher'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Ödev Ata'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          const EducationHubIntro(
            headline: 'Atanan Ödevler',
            subtitle:
                'Öğrenci ana ekranında Ödevler bölümünde görünür. '
                'Matematik ve Türkçe soru oturumu; diğer alanlar etkinlik ödevi.',
          ),
          if (list.isEmpty)
            const EducationStatusPanel(
              title: 'Henüz Ödev Yok',
              body: 'Sağ alttan yeni ödev oluştur.',
              icon: Icons.assignment_outlined,
            )
          else
            for (final a in list) ...[
              LulunaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.title,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      HomeworkCatalog.isQuestionSession(a.skill)
                          ? '${a.skill.label} · ${AnalyticsService.categoryLabel(a.category)} · '
                              '${a.difficulty.label} · ${a.questionCount} soru'
                          : '${a.skill.label} · ${AnalyticsService.categoryLabel(a.category)} · '
                              '${a.difficulty.label}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: LulunaColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tamamlayan: ${a.completedStudentIds.length}/${a.studentIds.length}',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () async {
                          final ok = await showLulunaConfirmDialog(
                            context,
                            title: 'Ödev Silinsin mi?',
                            body:
                                '“${a.title}” ödevi kalıcı olarak silinecek.',
                            confirmLabel: 'Sil',
                            destructive: true,
                          );
                          if (!ok) return;
                          await ref
                              .read(assignmentRepositoryProvider)
                              .delete(a.id);
                          await ref
                              .read(assignmentCloudSyncProvider)
                              .delete(a.id);
                          ref.read(assignmentRefreshProvider.notifier).bump();
                          await notifyHomeworkDeleted(
                            read: ref.read,
                            assignmentId: a.id,
                          );
                        },
                        child: const Text('Sil'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openCreateSheet(BuildContext context, WidgetRef ref) async {
    final students =
        ref.read(teacherStudentsProvider).asData?.value ?? const [];
    if (students.isEmpty) {
      showLulunaSnack(
        context,
        message: 'Öğrenci listesi boş',
        icon: Icons.info_outline_rounded,
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: LulunaColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CreateAssignmentSheet(students: students),
    );
  }
}

class _CreateAssignmentSheet extends ConsumerStatefulWidget {
  const _CreateAssignmentSheet({required this.students});

  final List<StudentProfile> students;

  @override
  ConsumerState<_CreateAssignmentSheet> createState() =>
      _CreateAssignmentSheetState();
}

class _CreateAssignmentSheetState
    extends ConsumerState<_CreateAssignmentSheet> {
  SkillArea _skill = SkillArea.mathematics;
  String? _category;
  SkillTier _difficulty = SkillTier.medium;
  var _questionCount = 10;
  final _selected = <String>{};
  final _titleCtrl = TextEditingController();

  /// true: öğretmen kendi sorularını yazar.
  var _custom = false;
  final List<_QuestionDraft> _drafts = [_QuestionDraft()];
  String? _error;

  @override
  void initState() {
    super.initState();
    _category = HomeworkCatalog.categoriesFor(_skill).first.id;
    _selected.addAll(widget.students.map((e) => e.id));
    _syncTitle();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  List<({String id, String title})> get _categories =>
      HomeworkCatalog.categoriesFor(_skill);

  void _syncTitle() {
    final cat = AnalyticsService.categoryLabel(_category ?? '');
    _titleCtrl.text = '$cat – ${_difficulty.label}';
  }

  bool get _isQuestion => HomeworkCatalog.isQuestionSession(_skill);

  Future<void> _save() async {
    if (_selected.isEmpty || _category == null) return;
    final custom = <CustomQuestion>[];
    if (_custom) {
      for (final d in _drafts) {
        final q = d.build();
        if (q == null) {
          setState(() => _error =
              'Her soruda soru metni, en az 2 şık ve doğru şık seçili olmalı.');
          return;
        }
        custom.add(q);
      }
    }
    final teacherId =
        ref.read(authStateProvider)?.userId ?? 'demo-teacher-1';
    final assignment = HomeworkAssignment(
      id: _newHomeworkId(),
      teacherId: teacherId,
      title: _titleCtrl.text.trim().isEmpty
          ? 'Ödev'
          : _titleCtrl.text.trim(),
      skill: _skill,
      category: _custom ? customHomeworkCategory : _category!,
      difficulty: _difficulty,
      questionCount: _custom
          ? custom.length
          : (_isQuestion ? _questionCount : 1),
      studentIds: _selected.toList(),
      createdAt: DateTime.now(),
      customQuestions: custom,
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
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Ödev atandı: ${_selected.length} öğrenci'
              : 'Bu ödev seçili öğrencilere zaten atanmış ve henüz '
                  'yapılmadı.',
        ),
      ),
    );
  }

  List<Widget> _customEditor(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return [
      const SizedBox(height: 12),
      Text(
        'Soruyu yazın, 2–4 şık ekleyin ve doğru şıkkı işaretleyin. Görsel '
        'eklenemez; çocuk şıklara dokunarak cevaplar.',
        style: text.bodySmall,
      ),
      for (var i = 0; i < _drafts.length; i++) ...[
        const SizedBox(height: 12),
        Row(
          children: [
            Text('Soru ${i + 1}',
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const Spacer(),
            if (_drafts.length > 1)
              IconButton(
                tooltip: 'Soruyu sil',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() {
                  _drafts.removeAt(i).dispose();
                }),
              ),
          ],
        ),
        TextField(
          controller: _drafts[i].text,
          decoration: const InputDecoration(labelText: 'Soru metni'),
        ),
        for (var c = 0; c < _drafts[i].choices.length; c++)
          Row(
            children: [
              Radio<int>(
                value: c,
                // ignore: deprecated_member_use
                groupValue: _drafts[i].correct,
                // ignore: deprecated_member_use
                onChanged: (v) => setState(() => _drafts[i].correct = v),
              ),
              Expanded(
                child: TextField(
                  controller: _drafts[i].choices[c],
                  decoration: InputDecoration(
                    labelText: 'Şık ${c + 1}'
                        '${_drafts[i].correct == c ? ' (doğru)' : ''}',
                  ),
                ),
              ),
            ],
          ),
        if (_drafts[i].choices.length < 4)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Şık ekle'),
              onPressed: () => setState(() {
                _drafts[i].choices.add(TextEditingController());
              }),
            ),
          ),
      ],
      if (_drafts.length < 10)
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Soru ekle'),
          onPressed: () => setState(() => _drafts.add(_QuestionDraft())),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Yeni Ödev',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Hazır içerik')),
                ButtonSegment(value: true, label: Text('Kendi sorularım')),
              ],
              selected: {_custom},
              onSelectionChanged: (v) => setState(() {
                _custom = v.first;
                _error = null;
                if (_custom && _titleCtrl.text.contains('–')) {
                  _titleCtrl.text = 'Öğretmen soruları';
                } else if (!_custom) {
                  _syncTitle();
                }
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Başlık'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SkillArea>(
              // ignore: deprecated_member_use
              value: _skill,
              decoration: const InputDecoration(labelText: 'Beceri'),
              items: [
                for (final s in HomeworkCatalog.assignableSkills)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _skill = v;
                  _category = _categories.first.id;
                  if (!_isQuestion) _questionCount = 1;
                  _syncTitle();
                });
              },
            ),
            if (_custom) ..._customEditor(context) else ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _category,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: [
                for (final c in _categories)
                  DropdownMenuItem(value: c.id, child: Text(c.title)),
              ],
              onChanged: (v) {
                setState(() {
                  _category = v;
                  _syncTitle();
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SkillTier>(
              // ignore: deprecated_member_use
              value: _difficulty,
              decoration: const InputDecoration(labelText: 'Zorluk'),
              items: [
                for (final t in SkillTier.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _difficulty = v;
                  _syncTitle();
                });
              },
            ),
            if (_isQuestion) ...[
              const SizedBox(height: 12),
              Text('Soru sayısı: $_questionCount'),
              Slider(
                value: _questionCount.toDouble(),
                min: 5,
                max: 20,
                divisions: 3,
                label: '$_questionCount',
                onChanged: (v) => setState(() => _questionCount = v.round()),
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                'Bu ödev ilgili etkinliği açar (soru oturumu değil).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            ],
            const SizedBox(height: 8),
            Text(
              'Öğrenciler',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final s in widget.students)
              CheckboxListTile(
                value: _selected.contains(s.id),
                title: Text(s.name),
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (on) {
                  setState(() {
                    if (on == true) {
                      _selected.add(s.id);
                    } else {
                      _selected.remove(s.id);
                    }
                  });
                },
              ),
            const SizedBox(height: 12),
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 8),
            ],
            LulunaPrimaryButton(
              label: 'Kaydet',
              onPressed: _selected.isEmpty ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionDraft {
  final text = TextEditingController();
  final choices = [TextEditingController(), TextEditingController()];
  int? correct;

  CustomQuestion? build() {
    final t = text.text.trim();
    final cs = [
      for (final c in choices)
        if (c.text.trim().isNotEmpty) c.text.trim(),
    ];
    final idx = correct;
    if (t.isEmpty || cs.length < 2 || idx == null) return null;
    final answer = choices[idx].text.trim();
    if (answer.isEmpty) return null;
    return CustomQuestion(text: t, choices: cs, answer: answer);
  }

  void dispose() {
    text.dispose();
    for (final c in choices) {
      c.dispose();
    }
  }
}
