import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../data/providers.dart';
import '../data/concept_repository.dart';
import '../domain/concept_models.dart';
import 'concept_providers.dart';

/// Öğretmen: kavram seç → modüllere yay → toplu önizleme/onay.
class TeacherConceptScreen extends ConsumerStatefulWidget {
  const TeacherConceptScreen({super.key});

  @override
  ConsumerState<TeacherConceptScreen> createState() =>
      _TeacherConceptScreenState();
}

class _TeacherConceptScreenState extends ConsumerState<TeacherConceptScreen> {
  Concept? _selected;
  final _text = TextEditingController();
  var _busy = false;
  ConceptAssignment? _preview;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Öğretmenin yazdığı kavram; katalogda varsa onu kullanır.
  Concept? _conceptFromText() {
    final name = _text.text.trim();
    if (name.isEmpty) return null;
    final known = ref.read(conceptRepositoryProvider).byName(name);
    if (known != null) return known;
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9çğıöşü]+'), '_');
    return Concept(
      id: 'c_ozel_$slug',
      name: name[0].toUpperCase() + name.substring(1),
      category: ConceptCategory.other,
      imagePromptSeed: 'tek $name, sade arka plan, merkezde',
      relatedSkills: ConceptModule.values,
    );
  }

  Future<void> _generate() async {
    final concept = _conceptFromText() ?? _selected;
    if (concept == null) {
      setState(() => _error = 'Bir kavram yazın ya da örneklerden seçin.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final students =
          ref.read(teacherStudentsProvider).asData?.value ?? const [];
      final studentId =
          students.isNotEmpty ? students.first.id : 'demo-student-1';
      final teacherId =
          ref.read(authStateProvider)?.userId ?? 'demo-teacher-1';
      final a = await ref.read(conceptAssignmentsProvider.notifier).createAndGenerate(
            concept: concept,
            studentId: studentId,
            teacherId: teacherId,
          );
      if (!mounted) return;
      setState(() {
        _preview = a;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  Future<void> _publish() async {
    final id = _preview?.id;
    if (id == null) return;
    await ref.read(conceptAssignmentsProvider.notifier).publish(id);
    final all = ref.read(conceptAssignmentsProvider);
    ConceptAssignment? next;
    for (final a in all) {
      if (a.id == id) next = a;
    }
    setState(() => _preview = next);
    if (!mounted) return;
    showLulunaSnack(
      context,
      message: 'Kavram içerikleri yayınlandı',
      icon: Icons.check_circle_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(conceptAssignmentsProvider);
    final textTheme = Theme.of(context).textTheme;

    return EducationChromeScaffold(
      title: 'Kavram Motoru',
      pinHeader: false,
      onBack: () => context.go('/teacher'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          const EducationHubIntro(
            headline: 'Tek Kavram → 15 Alan',
            subtitle:
                'Örn. “Elma” seçildiğinde dinleme, matematik, Türkçe, çizgi, '
                'boyama, eşleştirme, örüntü, veri, hafıza, konuşma, duygu, '
                'rutin, AAC, yapboz… için ayrı içerik üretilir.',
          ),
          Text(
            'Kavramı Yazın',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'Örn. Muz, Otobüs, Kızgın, Diş fırçası',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() => _selected = null),
            onSubmitted: (_) => _busy ? null : _generate(),
          ),
          const SizedBox(height: 12),
          Text(
            'ya da bir örnek seçin',
            style: textTheme.bodySmall
                ?.copyWith(color: LulunaColors.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in ConceptRepository.catalog)
                ChoiceChip(
                  label: Text('${c.name} (${c.category.label})'),
                  selected: _selected?.id == c.id,
                  onSelected: (_) => setState(() {
                    _selected = c;
                    _text.clear();
                  }),
                ),
            ],
          ),
          if (_selected != null) ...[
            const SizedBox(height: 12),
            Text(
              'Modüller: ${_selected!.relatedSkills.map((e) => e.label).join(', ')}',
              style: textTheme.bodyMedium,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: LulunaColors.error)),
          ],
          const SizedBox(height: 12),
          LulunaPrimaryButton(
            label: _busy ? 'Üretiliyor…' : 'Modüllere Yay ve Üret',
            busy: _busy,
            icon: Icons.auto_awesome,
            onPressed: _busy ? null : _generate,
          ),
          if (_preview != null) ...[
            const SizedBox(height: 24),
            Text(
              'Önizleme / Onay — ${_preview!.conceptName}',
              style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Durum: ${_preview!.status.name} · grup: ${_preview!.consistencyGroupId}',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            for (final o in _preview!.outputs) ...[
              LulunaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.previewTitle ?? o.module.label,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(o.previewBody ?? ''),
                    const SizedBox(height: 4),
                    Text(
                      'Rota: ${o.studentRoute ?? o.module.studentRoute} · '
                      'seed: ${o.imageSeed ?? '—'} · ${o.status.name}',
                      style: textTheme.bodySmall?.copyWith(
                        color: LulunaColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            LulunaPrimaryButton(
              label: 'Toplu Yayınla',
              icon: Icons.publish_outlined,
              onPressed: _preview!.status == ConceptAssignmentStatus.published
                  ? null
                  : _publish,
            ),
          ],
          const SizedBox(height: 28),
          Text(
            'Kayıtlı Atamalar',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (assignments.isEmpty)
            const EducationStatusPanel(
              title: 'Henüz Yok',
              body: 'Yukarıdan bir kavram üretin.',
            )
          else
            for (final a in assignments) ...[
              EducationBigTile(
                title: a.conceptName,
                subtitle: '${a.status.name} · ${a.outputs.length} modül',
                onTap: () => setState(() => _preview = a),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}
