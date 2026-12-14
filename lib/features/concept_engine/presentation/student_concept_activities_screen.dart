import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../domain/concept_models.dart';
import 'concept_providers.dart';

/// Öğrenci: yayınlanmış kavram içeriklerine modül rotalarıyla erişim.
class StudentConceptActivitiesScreen extends ConsumerWidget {
  const StudentConceptActivitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final published = ref
        .watch(conceptAssignmentsProvider)
        .where((a) => a.status == ConceptAssignmentStatus.published)
        .toList();
    final rows = <({String title, String? tag, VoidCallback onTap})>[];
    for (final a in published) {
      for (final o in a.outputs.where(
        (e) =>
            e.status == ConceptModuleOutputStatus.published ||
            e.status == ConceptModuleOutputStatus.ready,
      )) {
        rows.add(
          (
            title: o.previewTitle ?? o.module.label,
            tag: o.previewBody ?? a.conceptName,
            onTap: () {
              final route = o.studentRoute ?? o.module.studentRoute;
              context.push(route);
            },
          ),
        );
      }
    }

    return EducationHubPage(
      title: 'Kavram Etkinlikleri',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel:
              rows.isEmpty ? '0 Etkinlik' : '${rows.length} Etkinlik',
          headline: 'Hangisini oynayalım?',
          subtitle:
              'Öğretmenin hazırladığı oyunlar burada seni bekliyor.',
        ),
        if (rows.isEmpty)
          const EducationStatusPanel(
            title: 'Henüz Yayın Yok',
            body:
                'Öğretmen Kavram Motoru’ndan içerik yayınlayınca '
                'burada modül linkleri görünür.',
            icon: Icons.hub_outlined,
          )
        else
          for (var i = 0; i < rows.length; i++) ...[
            EducationCategoryRow(
              title: rows[i].title,
              icon: Icons.auto_awesome_outlined,
              accent: EducationAccent.at(i),
              onTap: rows[i].onTap,
            ),
            if (i != rows.length - 1) const SizedBox(height: 14),
          ],
      ],
    );
  }
}
