import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../data/models/skill_level.dart';

class StudentModule {
  const StudentModule({
    required this.title,
    required this.subtitle,
    required this.skill,
    required this.icon,
    required this.route,
    this.iconBackground = const Color(0xFFD8E2FF),
    this.iconColor = LulunaColors.button,
  });

  final String title;
  final String subtitle;
  final SkillArea skill;
  final IconData icon;
  final String route;
  final Color iconBackground;
  final Color iconColor;
}

abstract final class StudentModules {
  static const categories = <StudentModule>[
    StudentModule(
      title: 'Matematik',
      subtitle: 'Sayılarla birlikte oynayalım',
      skill: SkillArea.mathematics,
      icon: Icons.calculate_rounded,
      route: '/student/math',
      iconBackground: Color(0xFFE0F2FE),
      iconColor: Color(0xFF0284C7),
    ),
    StudentModule(
      title: 'Türkçe',
      subtitle: 'Kelimelerle birlikte oynayalım',
      skill: SkillArea.language,
      icon: Icons.auto_stories_rounded,
      route: '/student/language',
      iconBackground: Color(0xFFFFF7ED),
      iconColor: Color(0xFFEA580C),
    ),
    StudentModule(
      title: 'Yapboz',
      subtitle: 'Parçaları yerine koy, resmi tamamla',
      skill: SkillArea.puzzle,
      icon: Icons.extension_rounded,
      route: '/student/puzzle',
      iconBackground: Color(0xFFF3E8FF),
      iconColor: Color(0xFF9333EA),
    ),
    StudentModule(
      title: 'Çizgi / Motor',
      subtitle: 'Çizgiyi yavaşça takip et',
      skill: SkillArea.tracing,
      icon: Icons.gesture_rounded,
      route: '/student/tracing',
      iconBackground: Color(0xFFEEF2FF),
      iconColor: Color(0xFF4F46E5),
    ),
    StudentModule(
      title: 'Boyama',
      subtitle: 'Bir şekil seç, içini boya',
      skill: SkillArea.coloring,
      icon: Icons.palette_rounded,
      route: '/student/coloring',
      iconBackground: Color(0xFFFCE7F3),
      iconColor: Color(0xFFDB2777),
    ),
    StudentModule(
      title: 'Eşleştirme',
      subtitle: 'Nesneleri doğru gruba bırak',
      skill: SkillArea.visualPerception,
      icon: Icons.category_rounded,
      route: '/student/categorize',
      iconBackground: Color(0xFFDCFCE7),
      iconColor: Color(0xFF16A34A),
    ),
    StudentModule(
      title: 'Mantık / Veri',
      subtitle: 'Bak, düşün, doğru olanı bul',
      skill: SkillArea.visualPerception,
      icon: Icons.psychology_rounded,
      route: '/student/cognition',
      iconBackground: Color(0xFFFEF3C7),
      iconColor: Color(0xFFD97706),
    ),
    StudentModule(
      title: 'Hafıza / Dikkat',
      subtitle: 'Kartları aç, eşlerini bul',
      skill: SkillArea.visualPerception,
      icon: Icons.visibility_rounded,
      route: '/student/memory',
      iconBackground: Color(0xFFE0F7FA),
      iconColor: Color(0xFF0891B2),
    ),
    StudentModule(
      title: 'Konuşma / Sosyal',
      subtitle: 'Bak, dinle, kendi sesinle dene',
      skill: SkillArea.communication,
      icon: Icons.forum_rounded,
      route: '/student/speech',
      iconBackground: Color(0xFFFFE4E6),
      iconColor: Color(0xFFE11D48),
    ),
    StudentModule(
      title: 'Günlük Yaşam',
      subtitle: 'Günlük küçük sohbetler',
      skill: SkillArea.dailyLife,
      icon: Icons.cottage_rounded,
      route: '/student/daily-life',
      iconBackground: Color(0xFFCCFBF1),
      iconColor: Color(0xFF0F766E),
    ),
  ];

  static const concept = StudentModule(
    title: 'Kavram Etkinlikleri',
    subtitle: 'Öğretmeninin hazırladığı oyunlar',
    skill: SkillArea.language,
    icon: Icons.auto_awesome_rounded,
    route: '/student/concepts',
    iconBackground: Color(0xFFEDE9FE),
    iconColor: Color(0xFF7C3AED),
  );

  static const all = <StudentModule>[
    ...categories,
    concept,
  ];
}
