import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../core/canvas/canvas_engine.dart';

/// Boyama — şekil seçim hub’ı.
class ColoringHubScreen extends StatelessWidget {
  const ColoringHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final n = CanvasPalette.figureLabels.length;
    return EducationHubPage(
      title: 'Boyama',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel: '$n Şekil',
          headline: 'Hangisini boyayalım?',
          subtitle: 'Bir şekil seç, fırçanla içini boya.',
        ),
        for (var i = 0; i < n; i++) ...[
          EducationCategoryRow(
            title: CanvasPalette.figureLabels[i],
            icon: CanvasPalette.iconFor(i),
            accent: EducationAccent.at(i),
            onTap: () => context.push(
              '/student/coloring/${CanvasPalette.figureIds[i]}',
            ),
          ),
          if (i != n - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }
}
