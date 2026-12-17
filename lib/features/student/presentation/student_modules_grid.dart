import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/app_features.dart';
import '../data/student_modules.dart';
import '../../../core/feature_flags.dart';

/// Öğrenme kategorileri grid’i — ana sayfa (store) ve /student/learn ortak.
class StudentModulesGrid extends StatelessWidget {
  const StudentModulesGrid({
    super.key,
    this.includeConceptWhenTeacher = true,
    this.bottomSpacing = 8,
  });

  /// Öğretmen açıkken kavram satırını göster.
  final bool includeConceptWhenTeacher;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    final modules = StudentModules.categories;
    final showConcept =
        includeConceptWhenTeacher && AppFeatures.enableTeacher;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: modules.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: 188,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
          ),
          itemBuilder: (context, index) {
            final m = modules[index];
            return EducationSquareTile(
              title: m.title,
              subtitle: m.subtitle,
              icon: m.icon,
              iconBackground: m.iconBackground,
              iconColor: m.iconColor,
              semanticLabel: '${m.title}. ${m.subtitle}',
              onTap: () => context.push(m.route),
            );
          },
        ),
        if (showConcept && FeatureFlags.paidFeatures) ...[
          const SizedBox(height: 14),
          _ConceptWideTile(
            module: StudentModules.concept,
            onTap: () => context.push(StudentModules.concept.route),
          ),
        ],
        SizedBox(height: bottomSpacing),
      ],
    );
  }
}

class _ConceptWideTile extends StatelessWidget {
  const _ConceptWideTile({
    required this.module,
    required this.onTap,
  });

  final StudentModule module;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = module.iconColor;
    return Semantics(
      button: true,
      label: '${module.title}. ${module.subtitle}',
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: LulunaBouncyTap(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: LulunaRadius.cardLargeBorder,
              boxShadow: LulunaShadows.card,
            ),
            child: Material(
              color: Colors.white,
              elevation: 0,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: LulunaRadius.cardLargeBorder,
                side: BorderSide(
                  color: accent.withValues(alpha: 0.20),
                  width: 1.2,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 18, 16),
                child: Row(
                  children: [
                    EducationModuleIcon(
                      icon: module.icon,
                      size: 60,
                      background: module.iconBackground,
                      foreground: module.iconColor,
                      radius: 18,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            module.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: LulunaColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            module.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              height: 1.3,
                              color: LulunaColors.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const LulunaForwardArrow(size: 48),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
