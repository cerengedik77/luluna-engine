import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../placement/domain/placement.dart';
import '../../placement/presentation/placement_screen.dart';
import '../domain/activity_models.dart';
import 'activity_session_controller.dart';

class CategoryHubScreen extends ConsumerWidget {
  const CategoryHubScreen({
    super.key,
    required this.title,
    required this.categories,
    required this.routePrefix,
    this.headline = 'Hangisiyle başlayalım?',
    this.subtitle = 'Birini seç, birlikte oynayalım.',
  });

  final String title;
  final List<ActivityCategoryDef> categories;
  final String routePrefix;
  final String headline;
  final String subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accessibility = ref.watch(educationAccessibilityProvider);
    final reduce = accessibility.reducedDistractionMode;

    return EducationHubPage(
      title: title,
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel: '${categories.length} Kategori',
          headline: headline,
          subtitle: reduce ? null : subtitle,
        ),
        for (var i = 0; i < categories.length; i++) ...[
          EducationCategoryRow(
            title: categories[i].title,
            icon: _iconFor(categories[i].iconName),
            accent: EducationAccent.at(i),
            onTap: () => context.push('$routePrefix/${categories[i].id}'),
          ),
          if (i != categories.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }

  IconData _iconFor(String name) {
    return switch (name) {
      'looks_one' => Icons.looks_one_outlined,
      'pin' => Icons.pin_outlined,
      'search' => Icons.search,
      'swap_vert' => Icons.swap_vert,
      'repeat' => Icons.repeat,
      'more_horiz' => Icons.more_horiz,
      'add' => Icons.add_circle_outline,
      'remove' => Icons.remove_circle_outline,
      'close' => Icons.close,
      'percent' => Icons.percent,
      'pie_chart' => Icons.pie_chart_outline,
      'menu_book' => Icons.menu_book_outlined,
      'bar_chart' => Icons.bar_chart,
      'table_chart' => Icons.table_chart_outlined,
      'checklist' => Icons.checklist,
      'sort_by_alpha' => Icons.sort_by_alpha,
      'quiz' => Icons.quiz_outlined,
      'compare_arrows' => Icons.compare_arrows,
      'sync_alt' => Icons.sync_alt,
      'record_voice_over' => Icons.record_voice_over_outlined,
      'category' => Icons.category_outlined,
      'view_timeline' => Icons.view_timeline_outlined,
      'reorder' => Icons.reorder,
      _ => Icons.extension_outlined,
    };
  }
}

class DifficultySelectScreen extends ConsumerWidget {
  const DifficultySelectScreen({
    super.key,
    required this.title,
    required this.skill,
    required this.categoryId,
    required this.routePrefix,
  });

  final String title;
  final SkillArea skill;
  final String categoryId;
  final String routePrefix;

  /// Açık olan en yüksek seviye. Seviye kaydı yoksa hepsi açık.
  /// Kayıtlı seviyede son 10 ilk denemenin %80'i doğruysa bir üstü açılır.
  int _maxOpenTier(WidgetRef ref) {
    final key = SkillKeys.fromCategory(categoryId);
    if (key == null) return SkillTier.values.length - 1;
    final studentId = ref.watch(placementStudentIdProvider);
    final approved = ref.watch(approvedSkillTiersProvider(studentId))[key];
    if (approved == null) return SkillTier.values.length - 1;
    final recent = [
      for (final a in ref
          .watch(activityAttemptRepositoryProvider)
          .forStudent(studentId)
          .reversed)
        if (a.category == categoryId &&
            a.difficulty == approved.name &&
            !isPlacementAttempt(a))
          a,
    ].take(10).toList();
    final ok = recent.where((a) => a.correct).length;
    final unlocked = recent.length >= 10 && ok >= 8;
    final max = approved.index + (unlocked ? 1 : 0);
    return max.clamp(0, SkillTier.values.length - 1);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accessibility = ref.watch(educationAccessibilityProvider);
    final reduce = accessibility.reducedDistractionMode;
    final maxOpen = _maxOpenTier(ref);

    return EducationHubPage(
      title: title,
      onBack: () => lulunaGoBack(context, fallbackLocation: routePrefix),
      children: [
        EducationHubIntro(
          pillLabel: '3 Seviye',
          headline: 'Seviye Seç',
          subtitle: reduce
              ? null
              : 'İstediğin seviyeyi seçip başlayabilirsin.',
        ),
        for (var i = 0; i < SkillTier.values.length; i++) ...[
          EducationCategoryRow(
            title: SkillTier.values[i].label,
            icon: i > maxOpen
                ? Icons.lock_outline_rounded
                : switch (SkillTier.values[i]) {
                    SkillTier.easy => Icons.looks_one_rounded,
                    SkillTier.medium => Icons.looks_two_rounded,
                    SkillTier.hard => Icons.looks_3_rounded,
                  },
            accent: EducationAccent.at(i),
            chipLabel: i > maxOpen ? 'Kilitli' : null,
            onTap: i > maxOpen
                ? () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Bu seviye, önceki seviyede başarı artınca ya da '
                          'öğretmen açınca açılır.',
                        ),
                      ),
                    )
                : () => context.push(
                      '$routePrefix/$categoryId/${SkillTier.values[i].name}',
                    ),
          ),
          if (i != SkillTier.values.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }
}
