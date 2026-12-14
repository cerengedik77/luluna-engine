import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../data/scenario_catalog.dart';

class DailyLifeHubScreen extends StatelessWidget {
  const DailyLifeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scenarios = ScenarioCatalog.all;
    final count = 1 + scenarios.length;
    var index = 0;

    return EducationHubPage(
      title: 'Günlük Yaşam',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel: '$count Kategori',
          headline: 'Bugün ne yapalım?',
          subtitle: 'İstersen panoyu aç, istersen bir senaryo seç.',
        ),
        EducationCategoryRow(
          title: 'AAC Panosu',
          icon: Icons.grid_view,
          accent: EducationAccent.at(index++),
          onTap: () => context.push('/student/daily-life/aac'),
        ),
        const SizedBox(height: 22),
        EducationHubIntro(
          headline: 'Senaryolar',
          subtitle: 'Günlük yaşam diyalogları.',
          showCheck: false,
        ),
        for (var i = 0; i < scenarios.length; i++) ...[
          EducationCategoryRow(
            title: scenarios[i].title,
            icon: _iconFor(scenarios[i].id),
            accent: EducationAccent.at(index++),
            onTap: () => context.push('/student/daily-life/${scenarios[i].id}'),
          ),
          if (i != scenarios.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }

  IconData _iconFor(String id) => switch (id) {
        'restaurant' => Icons.restaurant_outlined,
        'market' => Icons.storefront_outlined,
        'grocery' => Icons.local_convenience_store_outlined,
        'bakery' => Icons.cake_outlined,
        _ => Icons.handshake_outlined,
      };
}
