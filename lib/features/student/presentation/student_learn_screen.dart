import 'package:flutter/material.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/app_features.dart';
import '../data/student_modules.dart';
import 'student_modules_grid.dart';

class StudentLearnScreen extends StatelessWidget {
  const StudentLearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return WithEducationAccessibility(
      child: Scaffold(
        body: LulunaAtmosphericBackground(
          studentHome: true,
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 40),
              children: [
                EducationHubHeader(
                  title: 'Öğrenme',
                  onBack: () => lulunaGoBack(
                    context,
                    fallbackLocation: '/student',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: LulunaColors.primary.withValues(
                              alpha: 0.05,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Bugün harika öğreniyorsun!',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF5A6468),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8EFFE),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${StudentModules.categories.length + (AppFeatures.enableTeacher ? 1 : 0)} Kategori',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: LulunaColors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      const StudentModulesGrid(bottomSpacing: 0),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
