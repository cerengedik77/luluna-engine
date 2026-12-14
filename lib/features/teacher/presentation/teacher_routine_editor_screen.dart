import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/routine/routine_engine.dart';
import '../../../data/providers.dart';
import '../../daily_life/data/routine_sequence_catalog.dart';

/// Öğretmen: basit rutin seti ekleme formu.
class TeacherRoutineEditorScreen extends ConsumerStatefulWidget {
  const TeacherRoutineEditorScreen({super.key});

  @override
  ConsumerState<TeacherRoutineEditorScreen> createState() =>
      _TeacherRoutineEditorScreenState();
}

class _TeacherRoutineEditorScreenState
    extends ConsumerState<TeacherRoutineEditorScreen> {
  final _title = TextEditingController();
  final _steps = <TextEditingController>[
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];
  var _busy = false;

  @override
  void dispose() {
    _title.dispose();
    for (final c in _steps) {
      c.dispose();
    }
    super.dispose();
  }

  void _addStep() {
    setState(() => _steps.add(TextEditingController()));
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final labels = [
      for (final c in _steps)
        if (c.text.trim().isNotEmpty) c.text.trim(),
    ];
    if (title.isEmpty || labels.length < 2) {
      showLulunaSnack(
        context,
        message: 'Başlık ve en az 2 adım gerekli.',
        icon: Icons.info_outline_rounded,
        isError: true,
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
      RoutineSequenceCatalog.addCustom(
        RoutineSequenceActivity(
          id: id,
          title: title,
          steps: [
            for (var i = 0; i < labels.length; i++)
              RoutineStep(
                id: 's$i',
                label: labels[i],
                iconName: 'circle',
              ),
          ],
        ),
      );
      await RoutineSequenceCatalog.persistToPrefs(
        ref.read(sharedPreferencesProvider),
      );
      if (!mounted) return;
      showLulunaSnack(
        context,
        message: '"$title" rutin sıralamaya eklendi.',
        icon: Icons.check_circle_rounded,
      );
      context.pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return EducationChromeScaffold(
      title: 'Rutin Sıralama Ekle',
      pinHeader: false,
      onBack: () => context.pop(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          const EducationHubIntro(
            headline: 'Yeni Rutin',
            subtitle: 'Başlık ve sırayla adımları girin. Öğrenci günlük yaşamda görür.',
          ),
          TextField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'Rutin başlığı',
              hintText: 'Örn. Okul dönüşü',
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Adımlar (sırayla)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _steps.length; i++) ...[
            TextField(
              controller: _steps[i],
              decoration: InputDecoration(
                labelText: 'Adım ${i + 1}',
              ),
            ),
            const SizedBox(height: 8),
          ],
          LulunaSecondaryButton(
            label: 'Adım Ekle',
            icon: Icons.add,
            onPressed: _busy ? null : _addStep,
          ),
          const SizedBox(height: 24),
          LulunaPrimaryButton(
            label: 'Kaydet',
            busy: _busy,
            onPressed: _busy ? null : _save,
          ),
          ],
        ),
      ),
    );
  }
}
