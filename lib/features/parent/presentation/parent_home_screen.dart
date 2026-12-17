import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/app_features.dart';
import '../../../data/models/family_linking.dart';
import '../../../data/providers.dart';
import '../../account/presentation/profile_screen.dart';
import '../../analytics/presentation/analytics_providers.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../engine/domain/bep_metrics.dart';
import '../../engine/domain/skill_map.dart';
import '../../engine/presentation/engine_providers.dart';
import '../../engine/presentation/teacher_engine_section.dart';
import '../../family/presentation/family_pin_sheet.dart';
import '../../family/presentation/student_invite_ui.dart';
import '../../feedback/presentation/feedback_sheet.dart';
import '../data/parent_weekly_goal.dart';

/// Stitch veli paneli — teal vurgular.
abstract final class _ParentStitch {
  static const teal = Color(0xFF00434B);
  static const tealDeep = Color(0xFF0D5964);
  static const accentBlue = Color(0xFF2A75D3);
  static const accentPurple = Color(0xFF9333EA);
  static const accentGreen = Color(0xFF16A34A);
  static const surface = Color(0xFFF7F9FA);
  static const cardShadow = [
    BoxShadow(
      color: Color(0x0F00434B),
      blurRadius: 30,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x0800434B),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  /// EducationHeroArea tarzı hafif renkli kenar + soft glow.
  static BoxDecoration softAccentCard(Color accent) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: accent.withValues(alpha: 0.22),
        width: 1.2,
      ),
      boxShadow: [
        ...cardShadow,
        BoxShadow(
          color: accent.withValues(alpha: 0.10),
          blurRadius: 20,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
}

/// Veli ana ekranı — izleme / profil / erişilebilirlik.
class ParentHomeScreen extends ConsumerStatefulWidget {
  const ParentHomeScreen({super.key});

  /// Çocuk → veli dönüşünde otomatik değerlendirme için prefs anahtarı.
  static const pendingAutoFeedbackAfterChildKey =
      'pending_auto_feedback_after_child';

  @override
  ConsumerState<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends ConsumerState<ParentHomeScreen> {
  static const _dismissedKey = 'parent_invite_card_dismissed';
  static const _feedbackPromptedKey = 'has_prompted_auto_feedback';
  /// İlk veli paneli ziyaretindeki deneme sayısı.
  static const _feedbackBaselineKey = 'auto_feedback_attempt_baseline';
  static const _autoFeedbackAfterNewAttempts = 5;

  bool _inviteCardDismissed = false;
  bool _feedbackPrompted = false;
  var _weeklyGoal = ParentWeeklyGoal.defaultGoal;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _inviteCardDismissed = prefs.getBool(_dismissedKey) ?? false;
    _feedbackPrompted = prefs.getBool(_feedbackPromptedKey) ?? false;
    _weeklyGoal = ParentWeeklyGoal.read(prefs);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAutoFeedbackPrompt();
    });
  }

  Future<void> _pickWeeklyGoal() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _WeeklyGoalPickerSheet(currentGoal: _weeklyGoal),
    );
    if (picked == null || !mounted) return;
    await ParentWeeklyGoal.write(
      ref.read(sharedPreferencesProvider),
      picked,
    );
    setState(() => _weeklyGoal = picked);
  }

  int _matchingAttemptCount() {
    final attempts = ref.read(activityAttemptRepositoryProvider).loadAll();
    final auth = ref.read(authStateProvider);
    final authId = auth?.userId ?? '';
    final educationId =
        ref.read(currentStudentProfileProvider).asData?.value?.id;
    return [
      for (final a in attempts)
        if (FamilyLinking.parentWatches(
          attemptStudentId: a.studentId,
          parentAuthId: authId,
          parentEmail: auth?.email,
          educationStudentId: educationId,
        ))
          a,
    ].length;
  }

  void _checkAutoFeedbackPrompt() {
    if (!mounted) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final matching = _matchingAttemptCount();

    // İlk veli paneli ziyareti: sayaç al, asla sheet açma.
    final baseline = prefs.getInt(_feedbackBaselineKey);
    if (baseline == null) {
      prefs.setInt(_feedbackBaselineKey, matching);
      prefs.setBool(ParentHomeScreen.pendingAutoFeedbackAfterChildKey, false);
      return;
    }

    // Sadece çocuk modundan PIN ile dönüşte değerlendir.
    final fromChild =
        prefs.getBool(ParentHomeScreen.pendingAutoFeedbackAfterChildKey) ??
            false;
    prefs.setBool(ParentHomeScreen.pendingAutoFeedbackAfterChildKey, false);
    if (!fromChild || _feedbackPrompted) return;
    if (matching < baseline + _autoFeedbackAfterNewAttempts) return;

    _feedbackPrompted = true;
    prefs.setBool(_feedbackPromptedKey, true);
    showLuLunaFeedbackSheet(context);
  }

  void _dismissInviteCard() {
    setState(() => _inviteCardDismissed = true);
    ref.read(sharedPreferencesProvider).setBool(_dismissedKey, true);

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF4FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.key_rounded,
                  size: 32,
                  color: LulunaColors.button,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Davet Kodu Gizlendi',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Öğretmeniniz için davet koduna dilediğiniz zaman sağ üstteki Profil sekmesinden ulaşabilirsiniz.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.45,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: LulunaColors.button,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Anladım',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _parentChildRoute() {
    final auth = ref.read(authStateProvider);
    final authId = auth?.userId ?? '';
    final educationId =
        ref.read(currentStudentProfileProvider).asData?.value?.id;
    final id = (educationId != null && educationId.isNotEmpty)
        ? educationId
        : FamilyLinking.studentRecordId(
            authUserId: authId,
            email: auth?.email,
          );
    return '/parent/child/$id';
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final app = ref.watch(appStateProvider);
    final accessibility = ref.watch(educationAccessibilityProvider);
    ref.watch(analyticsRefreshProvider);
    final attempts = ref.watch(activityAttemptRepositoryProvider).loadAll();
    final overview = ref.watch(parentAnalyticsOverviewProvider);
    final textTheme = Theme.of(context).textTheme;
    final childName = app.profile?.name.trim();
    final veliName = auth?.displayName?.trim();
    final reduce = accessibility.reducedDistractionMode;
    final authId = auth?.userId ?? '';
    final educationId =
        ref.watch(currentStudentProfileProvider).asData?.value?.id;

    final matchingAttempts = [
      for (final a in attempts)
        if (FamilyLinking.parentWatches(
          attemptStudentId: a.studentId,
          parentAuthId: authId,
          parentEmail: auth?.email,
          educationStudentId: educationId,
        ))
          a,
    ];

    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final weekAttempts = [
      for (final a in matchingAttempts)
        if (!a.attemptedAt.isBefore(weekStart)) a,
    ];
    final weekSessions = <String>{
      for (final a in weekAttempts) '${a.skill}|${a.category}|${a.attemptedAt.day}',
    }.length;
    final weekDone = weekSessions.clamp(0, _weeklyGoal);
    final analytics = overview.isEmpty ? null : overview.first.analytics;
    final successPct = analytics == null || analytics.attempts.isEmpty
        ? null
        : (analytics.successRate * 100).round();
    final totalWeekLike = weekAttempts.isNotEmpty
        ? weekAttempts.length
        : (analytics?.completedActivities ?? 0);
    final hasChild = childName != null && childName.isNotEmpty;
    final displayChild = hasChild ? childName : 'Çocuğunuz';
    final focusLabel = successPct == null
        ? '—'
        : successPct >= 70
            ? 'İyi'
            : successPct >= 40
                ? 'Orta'
                : 'Gelişiyor';

    return EducationAccessibilityScope(
      textScale: accessibility.textScaleFactor,
      highContrast: accessibility.highContrast,
      child: Scaffold(
        backgroundColor: _ParentStitch.surface,
        body: LulunaAtmosphericBackground(
          studentHome: true,
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 16, 40),
              children: [
                    _ParentHeader(childName: hasChild ? childName : null),
                    const SizedBox(height: 12),
                    const OfflineStatusBanner(),
                    _GreetingBlock(
                      veliName: veliName,
                      childName: hasChild ? childName : null,
                      reduce: reduce,
                      textTheme: textTheme,
                    ),
                    const SizedBox(height: 20),
                    _SectionLabel(
                      title: 'Çocuğun Ekranı',
                      trailing: Text(
                        'Öğrenci Modu',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      trailingIcon: Icons.chevron_right_rounded,
                      trailingColor: const Color(0xFF1E293B),
                    ),
                    const SizedBox(height: 8),
                    _ChildScreenHeroCard(
                      title: hasChild
                          ? '$childName Öğrenmeye Başlasın'
                          : 'Çocuğun Ekranını Aç',
                      reduce: reduce,
                      onTap: () async {
                        await enterChildMode(ref, context);
                        if (mounted) _checkAutoFeedbackPrompt();
                      },
                    ),
                    const SizedBox(height: 20),
                    _SectionLabel(
                      title: 'Çocuk Profili',
                      trailing: Text(
                        'Detaylar',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      onTrailingTap: () => context.push('/onboarding/profile'),
                    ),
                    const SizedBox(height: 8),
                    _ChildProfileCard(
                      name: hasChild ? childName : 'Henüz Profil Kaydı Yok',
                      hasChild: hasChild,
                      ageGroup: app.profile?.ageGroup,
                      primaryFocus: app.profile?.primaryFocus,
                      onTap: () => context.push('/onboarding/profile'),
                    ),
                    if (AppFeatures.enableTeacher && !_inviteCardDismissed) ...[
                      const SizedBox(height: 12),
                      ParentInviteCodeCard(
                        reduce: reduce,
                        onClose: _dismissInviteCard,
                      ),
                    ],
                    const SizedBox(height: 20),
                    _SectionLabel(
                      title: 'İlerleme Özeti',
                      trailing: Text(
                        'Bu Hafta',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ProgressSummaryCard(
                      childName: displayChild,
                      weekDone: weekDone,
                      weekGoal: _weeklyGoal,
                      weekActivityCount: totalWeekLike,
                      successPct: successPct,
                      focusLabel: focusLabel,
                      showTeacherNote: AppFeatures.enableTeacher,
                      reduce: reduce,
                      onTap: () => context.push(_parentChildRoute()),
                      onEditWeeklyGoal: _pickWeeklyGoal,
                    ),
                    const SizedBox(height: 20),
                    _SectionLabel(
                      title: 'Bu Ay Neler Çalışılıyor',
                      trailing: Text(
                        'Evde Deneyin',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _LearningGoalsCard(
                      studentId: matchingAttempts.isNotEmpty
                          ? matchingAttempts.last.studentId
                          : (educationId ?? authId),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ParentHeader extends StatelessWidget {
  const _ParentHeader({this.childName});

  final String? childName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Veli Paneli',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: LulunaColors.onSurface,
            ),
          ),
        ),
        if (childName != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFCCFBF1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFF10B981),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  childName!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _ParentStitch.teal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
        ],
        const HomeProfileButton(),
      ],
    );
  }
}

class _GreetingBlock extends StatelessWidget {
  const _GreetingBlock({
    required this.veliName,
    required this.childName,
    required this.reduce,
    required this.textTheme,
  });

  final String? veliName;
  final String? childName;
  final bool reduce;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final name = _greetingName(veliName);
    final hello = name == null ? 'Merhaba' : 'Merhaba, $name';
    final subtitle = childName == null
        ? 'Çocuğunuzun bireysel gelişim yolculuğunu takip edin ve öğrenci modunu başlatın.'
        : '$childName\'nin bireysel gelişim yolculuğunu takip edin ve öğrenci modunu başlatın.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!reduce)
          const Row(
            children: [
              Padding(
                padding: EdgeInsets.only(right: 6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFF0D9488),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(width: 6, height: 6),
                ),
              ),
              Text(
                'Özel Eğitim Takip Portalı',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F766E),
                ),
              ),
            ],
          ),
        if (!reduce) const SizedBox(height: 6),
        Text(
          hello,
          style: textTheme.headlineSmall?.copyWith(
            fontSize: 24,
            height: 1.25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: const Color(0xFF0F172A),
          ),
        ),
        if (!reduce) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 13,
              height: 1.45,
              color: const Color(0xFF64748B),
            ),
          ),
        ],
      ],
    );
  }

  /// Rol kelimesi ("Veli") isim gibi durmasın: "Veli Ahmet" → "Ahmet".
  static String? _greetingName(String? raw) {
    if (raw == null) return null;
    final cleaned = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.toLowerCase() != 'veli')
        .join(' ')
        .trim();
    return cleaned.isEmpty ? null : cleaned;
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    this.trailing,
    this.trailingIcon,
    this.trailingColor,
    this.onTrailingTap,
  });

  final String title;
  final Widget? trailing;
  final IconData? trailingIcon;
  final Color? trailingColor;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
        if (trailing != null) ...[
          trailing!,
          if (trailingIcon != null)
            Icon(
              trailingIcon,
              size: 16,
              color: trailingColor ?? const Color(0xFF64748B),
            ),
        ],
      ],
    );
    if (onTrailingTap == null) return row;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTrailingTap,
      child: row,
    );
  }
}

class _ChildScreenHeroCard extends StatelessWidget {
  const _ChildScreenHeroCard({
    required this.title,
    required this.onTap,
    required this.reduce,
  });

  final String title;
  final VoidCallback onTap;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    return LulunaBouncyTap(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: _ParentStitch.softAccentCard(_ParentStitch.accentBlue),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              right: -28,
              bottom: -36,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFFE0F2FE).withValues(alpha: 0.85),
                      const Color(0xFFEFF6FF).withValues(alpha: 0.35),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: -20,
              top: -40,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFCCFBF1).withValues(alpha: 0.45),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFE6F4FE), Color(0xFFD8EEFF)],
                      ),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      size: 34,
                      color: _ParentStitch.accentBlue,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  if (!reduce) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Duyusal sakinlik odaklı arayüz ile bugünkü eğlenceli etkinliklere adım atın.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: _ParentStitch.accentBlue,
                        boxShadow: [
                          BoxShadow(
                            color: _ParentStitch.accentBlue
                                .withValues(alpha: 0.32),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Hemen Başlat',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: Color(0xFFDBEAFE),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChildProfileCard extends StatelessWidget {
  const _ChildProfileCard({
    required this.name,
    required this.hasChild,
    required this.onTap,
    this.ageGroup,
    this.primaryFocus,
  });

  final String name;
  final bool hasChild;
  final String? ageGroup;
  final String? primaryFocus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final moduleLabel = primaryFocus != null && primaryFocus!.isNotEmpty
        ? primaryFocus!
        : (ageGroup != null && ageGroup!.isNotEmpty)
            ? ageGroup!
            : '1. Modül Aktif';

    return LulunaBouncyTap(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 96),
        padding: const EdgeInsets.fromLTRB(16, 18, 14, 18),
        decoration: _ParentStitch.softAccentCard(_ParentStitch.accentPurple),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF3E8FF), Color(0xFFE9D5FF)],
                ),
                border: Border.all(color: const Color(0xFFDDD6FE)),
              ),
              alignment: Alignment.center,
              child: const _ChildFaceIcon(size: 44),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      if (hasChild) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAF5FF),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFE9D5FF)),
                          ),
                          child: const Text(
                            'Öğrenci',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF7C3AED),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasChild
                        ? 'Bireysel Özel Eğitim Planı'
                        : 'Profil oluşturarak başlayın',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  if (hasChild) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        moduleLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const LulunaForwardArrow(
              size: 54,
              color: _ParentStitch.accentPurple,
            ),
          ],
        ),
      ),
    );
  }
}

/// Stitch çocuk profili avatarı (docs/çocuk_stitch).
class _ChildFaceIcon extends StatelessWidget {
  const _ChildFaceIcon({this.size = 40});

  final double size;

  static const _svg =
      '<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg">'
      '<ellipse cx="24" cy="24" rx="16" ry="17" fill="#FED7AA"/>'
      '<path d="M11 20C11 11 16 7 24 7C32 7 37 11 37 20C37 21.5 35.5 22.5 34 21C31 18 29 17 24 17C19 17 17 18 14 21C12.5 22.5 11 21.5 11 20Z" fill="#7C3AED"/>'
      '<path d="M11 19C11 19 9 12 15 9C19 7 24 7 24 7C24 7 16 9 14 17L11 19Z" fill="#6D28D9"/>'
      '<circle cx="19" cy="24" r="2" fill="#4C1D95"/>'
      '<circle cx="29" cy="24" r="2" fill="#4C1D95"/>'
      '<circle cx="19.5" cy="23.5" r="0.6" fill="#FFFFFF"/>'
      '<circle cx="29.5" cy="23.5" r="0.6" fill="#FFFFFF"/>'
      '<ellipse cx="15.5" cy="27.5" rx="2" ry="1.2" fill="#F472B6" fill-opacity="0.55"/>'
      '<ellipse cx="32.5" cy="27.5" rx="2" ry="1.2" fill="#F472B6" fill-opacity="0.55"/>'
      '<path d="M21 28C22 30 26 30 27 28" stroke="#831843" stroke-width="1.8" stroke-linecap="round"/>'
      '<path d="M15 41C15 36.5 19 35 24 35C29 35 33 36.5 33 41" fill="#8B5CF6"/>'
      '<path d="M21 35C22 37 26 37 27 35" fill="#EDE9FE"/>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      _svg,
      width: size,
      height: size,
    );
  }
}

class _ProgressSummaryCard extends StatelessWidget {
  const _ProgressSummaryCard({
    required this.childName,
    required this.weekDone,
    required this.weekGoal,
    required this.weekActivityCount,
    required this.successPct,
    required this.focusLabel,
    required this.showTeacherNote,
    required this.reduce,
    required this.onTap,
    required this.onEditWeeklyGoal,
  });

  final String childName;
  final int weekDone;
  final int weekGoal;
  final int weekActivityCount;
  final int? successPct;
  final String focusLabel;
  final bool showTeacherNote;
  final bool reduce;
  final VoidCallback onTap;
  final VoidCallback onEditWeeklyGoal;

  @override
  Widget build(BuildContext context) {
    final progress = (weekDone / weekGoal).clamp(0.0, 1.0);
    final subtitle = weekActivityCount == 0
        ? 'Bu hafta henüz etkinlik tamamlanmadı.'
        : '$childName bu hafta $weekActivityCount duyusal & bilişsel görevi tamamladı.';
    final successLabel =
        successPct == null ? 'Veri yok' : '%$successPct Başarı';

    return LulunaBouncyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: _ParentStitch.softAccentCard(_ParentStitch.accentGreen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFE6F9F0), Color(0xFFD1F5E2)],
                    ),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: const Icon(
                    Icons.insights_rounded,
                    size: 30,
                    color: Color(0xFF059669),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'İlerlemeyi Gör',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(999),
                              border:
                                  Border.all(color: const Color(0xFFD1FAE5)),
                            ),
                            child: Text(
                              successLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF047857),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!reduce) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Haftalık Tamamlanma',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onEditWeeklyGoal,
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$weekDone / $weekGoal Etkinlik',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _ParentStitch.teal,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.edit_outlined,
                                  size: 14,
                                  color: _ParentStitch.teal.withValues(
                                    alpha: 0.85,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF14B8A6),
                      ),
                    ),
                  ),
                  if (!reduce) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _StatusDotRow(
                            color: const Color(0xFF14B8A6),
                            label: 'Odaklanma: ',
                            value: focusLabel,
                          ),
                        ),
                        Expanded(
                          child: _StatusDotRow(
                            color: showTeacherNote
                                ? const Color(0xFFFBBF24)
                                : const Color(0xFF60A5FA),
                            label: showTeacherNote
                                ? 'Öğretmen Notu: '
                                : 'Durum: ',
                            value: showTeacherNote ? 'Yok' : 'Aktif',
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Ayrıntılı Gelişim Raporunu Aç',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF065F46),
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: Color(0xFF065F46),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusDotRow extends StatelessWidget {
  const _StatusDotRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF475569),
              ),
              children: [
                TextSpan(text: label),
                TextSpan(
                  text: value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Haftalık hedef seçimi — veli teal temalı kart ızgarası.
class _WeeklyGoalPickerSheet extends StatefulWidget {
  const _WeeklyGoalPickerSheet({required this.currentGoal});

  final int currentGoal;

  @override
  State<_WeeklyGoalPickerSheet> createState() => _WeeklyGoalPickerSheetState();
}

class _WeeklyGoalPickerSheetState extends State<_WeeklyGoalPickerSheet> {
  late int _selected = widget.currentGoal;

  static String _tempo(int goal) => switch (goal) {
        7 => 'Yumuşak başlangıç',
        10 => 'Önerilen',
        14 => 'Keyifli tempo',
        _ => 'Bol bol pratik',
      };

  static String _hint(int goal) => switch (goal) {
        7 => 'Günde yaklaşık 1 oyun',
        10 => 'Haftaya dengeli yayılır',
        14 => 'Günde yaklaşık 2 oyun',
        _ => 'Daha sık birlikte çalışın',
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A00434B),
            blurRadius: 28,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 12 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFECFDF8), Color(0xFFE0F2FE)],
                  ),
                  border: Border.all(color: const Color(0xFF99F6E4)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF5EEAD4), Color(0xFF0D9488)],
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x330D9488),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.flag_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Çocuğunuzun haftalık hedefi',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: _ParentStitch.teal,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Bu hafta birlikte kaç oyun tamamlayalım?',
                            style: textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF475569),
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.15,
                children: [
                  for (final goal in ParentWeeklyGoal.options)
                    _WeeklyGoalOptionCard(
                      goal: goal,
                      tempo: _tempo(goal),
                      hint: _hint(goal),
                      selected: _selected == goal,
                      recommended: goal == ParentWeeklyGoal.defaultGoal,
                      onTap: () => setState(() => _selected = goal),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              LulunaPrimaryButton(
                label: 'Hedefi seç',
                onPressed: () => Navigator.pop(context, _selected),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Vazgeç',
                  style: textTheme.labelLarge?.copyWith(
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyGoalOptionCard extends StatelessWidget {
  const _WeeklyGoalOptionCard({
    required this.goal,
    required this.tempo,
    required this.hint,
    required this.selected,
    required this.recommended,
    required this.onTap,
  });

  final int goal;
  final String tempo;
  final String hint;
  final bool selected;
  final bool recommended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = selected
        ? const Color(0xFF0D9488)
        : const Color(0xFFE2E8F0);
    final fill = selected ? const Color(0xFFF0FDFA) : Colors.white;

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: border,
              width: selected ? 2 : 1.2,
            ),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x220D9488),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ]
                : const [
                    BoxShadow(
                      color: Color(0x0800434B),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '$goal',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      letterSpacing: -0.8,
                      color: selected
                          ? const Color(0xFF0F766E)
                          : _ParentStitch.teal,
                    ),
                  ),
                  const Spacer(),
                  if (selected)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 22,
                      color: Color(0xFF0D9488),
                    )
                  else if (recommended)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCCFBF1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Öneri',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'oyun / hafta',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? const Color(0xFF0F766E)
                      : const Color(0xFF64748B),
                ),
              ),
              const Spacer(),
              Text(
                tempo,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? const Color(0xFF115E59)
                      : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Veli için sade hedef özeti: ne çalışılıyor, nerede, evde ne yapılabilir.
class _LearningGoalsCard extends ConsumerWidget {
  const _LearningGoalsCard({required this.studentId});
  final String studentId;

  static String _homeTip(String category) {
    final node = SkillMap.v1.resolve(category: category);
    return switch (node?.domain) {
      SkillDomain.math =>
        'Evde: sofrada çatal, elma, oyuncak gibi nesneleri birlikte sayın.',
      SkillDomain.language =>
        'Evde: kitaptaki resim için "kim, ne yapıyor, nerede?" diye sorun.',
      SkillDomain.dailyLiving =>
        'Evde: aynı adımları gerçek rutinde birlikte, sırayla yapın.',
      SkillDomain.social =>
        'Evde: aynada bir duyguyu birlikte gösterin ve adını söyleyin.',
      _ => 'Evde: kısa tutun, yaptığı anda içtenlikle övün.',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final List<GoalMetrics> metrics = studentId.isEmpty
        ? const []
        : ref.watch(goalMetricsProvider(studentId)).take(3).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: metrics.isEmpty
          ? const Text(
              'Çocuğunuz oynadıkça burada hangi becerileri çalıştığı ve '
              'evde neler yapabileceğiniz görünecek.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < metrics.length; i++) ...[
                  if (i > 0) const Divider(height: 24),
                  Text(
                    engineCategoryTitle(metrics[i].skill, metrics[i].category),
                    style: text.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(metrics[i].parentLabel),
                  const SizedBox(height: 4),
                  Text(
                    _homeTip(metrics[i].category),
                    style: text.bodySmall
                        ?.copyWith(color: const Color(0xFF64748B)),
                  ),
                ],
              ],
            ),
    );
  }
}
