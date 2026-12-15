import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../consent/pilot_consent.dart';
import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/app_features.dart';
import '../../../core/auth_error_mapper.dart';
import '../../../core/env.dart';
import '../../../data/models/user_role.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/family_session_repository.dart';
import '../../../data/services/permissions_service.dart';
import '../../analytics/presentation/analytics_refresh.dart';
import '../../assignments/presentation/assignment_providers.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../family/presentation/family_pin_sheet.dart';
import '../../family/presentation/family_session_providers.dart';
import '../../family/presentation/student_invite_ui.dart';
import '../../feedback/presentation/feedback_sheet.dart';
import '../../notifications/presentation/notification_controls.dart';
import '../../student/presentation/education_accessibility_sheet.dart';

/// Ana ekran başlığındaki tek profil girişi.
class HomeProfileButton extends StatelessWidget {
  const HomeProfileButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Profil',
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      onPressed: () => context.push('/profile'),
      icon: const Icon(
        Icons.person_outline_rounded,
        color: LulunaColors.onSurfaceVariant,
      ),
    );
  }
}

/// Bilgiler, erişilebilirlik, hesap / veri ve çıkış.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  var _busy = false;
  var _accessOpen = false;
  var _dataOpen = false;
  var _permOpen = false;
  var _notifOpen = false;
  var _contactOpen = false;

  static const _contactEmail = 'iletisim.luluna@gmail.com';
  static const _appVersion = '1.0.1';

  String _homeFor(UserRole? role) => switch (role) {
        UserRole.parent => '/parent',
        UserRole.teacher || UserRole.admin => '/teacher',
        _ => '/student',
      };

  String _logoutBody(UserRole? role) => switch (role) {
        UserRole.parent =>
          'Veli panelinden çıkılacak. İstediğiniz zaman tekrar giriş yapabilirsiniz.',
        UserRole.teacher || UserRole.admin =>
          'Öğretmen panelinden çıkılacak. İstediğiniz zaman tekrar giriş yapabilirsiniz.',
        _ =>
          'Hesabından çıkılacak. İstediğin zaman tekrar giriş yapabilirsin.',
      };

  Map<String, dynamic> _exportPayload() {
    final auth = ref.read(authStateProvider);
    final app = ref.read(appStateProvider);
    final attempts = ref.read(activityAttemptRepositoryProvider).loadAll();
    final homework = ref.read(assignmentRepositoryProvider).loadAll();

    final bySkill = <String, ({int correct, int wrong})>{};
    final byCategory = <String, ({int correct, int wrong})>{};
    for (final a in attempts) {
      final skill = bySkill[a.skill] ?? (correct: 0, wrong: 0);
      final cat = byCategory[a.category] ?? (correct: 0, wrong: 0);
      bySkill[a.skill] = a.correct
          ? (correct: skill.correct + 1, wrong: skill.wrong)
          : (correct: skill.correct, wrong: skill.wrong + 1);
      byCategory[a.category] = a.correct
          ? (correct: cat.correct + 1, wrong: cat.wrong)
          : (correct: cat.correct, wrong: cat.wrong + 1);
    }

    final sorted = [...attempts]
      ..sort((a, b) => b.attemptedAt.compareTo(a.attemptedAt));
    final recent = sorted.take(20).toList();

    return {
      'exportedAt': DateTime.now().toIso8601String(),
      'app': 'LuLuna',
      'version': _appVersion,
      'account': {
        'email': auth?.email,
        'displayName': auth?.displayName,
        'role': app.role?.name,
        'userId': auth?.userId,
      },
      'childProfile': app.profile?.toMap(),
      'stats': {
        'totalAttempts': attempts.length,
        'correct': attempts.where((a) => a.correct).length,
        'wrong': attempts.where((a) => !a.correct).length,
        'bySkill': {
          for (final e in bySkill.entries)
            e.key: {'correct': e.value.correct, 'wrong': e.value.wrong},
        },
        'byCategory': {
          for (final e in byCategory.entries)
            e.key: {'correct': e.value.correct, 'wrong': e.value.wrong},
        },
      },
      'recentAttempts': [
        for (final a in recent) a.toMap(),
      ],
      'attempts': [
        for (final a in attempts) a.toMap(),
      ],
      'homework': [
        for (final h in homework) h.toMap(),
      ],
    };
  }

  String _exportSummaryText(Map<String, dynamic> payload) {
    final account = payload['account'] as Map<String, dynamic>? ?? {};
    final child = payload['childProfile'] as Map<String, dynamic>?;
    final stats = payload['stats'] as Map<String, dynamic>? ?? {};
    final attempts = payload['attempts'] as List<dynamic>? ?? const [];
    final homework = payload['homework'] as List<dynamic>? ?? const [];
    final recent =
        payload['recentAttempts'] as List<dynamic>? ?? const [];
    final bySkill = stats['bySkill'] as Map<String, dynamic>? ?? {};
    final byCategory = stats['byCategory'] as Map<String, dynamic>? ?? {};
    final correct = stats['correct'] as int? ?? 0;
    final wrong = stats['wrong'] as int? ?? 0;
    final total = stats['totalAttempts'] as int? ?? attempts.length;
    final rate = total == 0 ? 0 : ((correct / total) * 100).round();

    final childName = (child?['name'] as String?)?.trim();
    final buf = StringBuffer()
      ..writeln('LuLuna veri özeti')
      ..writeln('Sürüm: ${payload['version'] ?? _appVersion}')
      ..writeln('Tarih: ${payload['exportedAt']}')
      ..writeln('')
      ..writeln('— Hesap —')
      ..writeln('E-posta: ${account['email'] ?? '—'}')
      ..writeln('Ad: ${account['displayName'] ?? '—'}')
      ..writeln('Rol: ${account['role'] ?? '—'}');
    if (childName != null && childName.isNotEmpty) {
      buf.writeln('');
      buf.writeln('— Çocuk profili —');
      buf.writeln('Ad: $childName');
      final ageGroup = child?['ageGroup'];
      if (ageGroup != null) buf.writeln('Yaş grubu: $ageGroup');
      final interests = child?['interests'];
      if (interests is List && interests.isNotEmpty) {
        buf.writeln('İlgi alanları: ${interests.join(', ')}');
      }
    }
    buf
      ..writeln('')
      ..writeln('— İlerleme —')
      ..writeln('Toplam deneme: $total')
      ..writeln('Doğru: $correct · Yanlış: $wrong · Başarı: %$rate');

    if (bySkill.isNotEmpty) {
      buf.writeln('');
      buf.writeln('Beceriye göre:');
      final skills = bySkill.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      for (final e in skills) {
        final m = e.value is Map ? Map<String, dynamic>.from(e.value as Map) : {};
        buf.writeln(
          '  • ${e.key}: ${m['correct'] ?? 0} doğru / ${m['wrong'] ?? 0} yanlış',
        );
      }
    }
    if (byCategory.isNotEmpty) {
      buf.writeln('');
      buf.writeln('Kategoriye göre:');
      final cats = byCategory.entries.toList()
        ..sort((a, b) {
          final aT = ((a.value is Map ? (a.value as Map)['correct'] : 0) as num? ?? 0) +
              ((a.value is Map ? (a.value as Map)['wrong'] : 0) as num? ?? 0);
          final bT = ((b.value is Map ? (b.value as Map)['correct'] : 0) as num? ?? 0) +
              ((b.value is Map ? (b.value as Map)['wrong'] : 0) as num? ?? 0);
          return bT.compareTo(aT);
        });
      for (final e in cats.take(12)) {
        final m = e.value is Map ? Map<String, dynamic>.from(e.value as Map) : {};
        buf.writeln(
          '  • ${e.key}: ${m['correct'] ?? 0} doğru / ${m['wrong'] ?? 0} yanlış',
        );
      }
    }

    buf
      ..writeln('')
      ..writeln('— Ödevler (${homework.length}) —');
    if (homework.isEmpty) {
      buf.writeln('Kayıt yok');
    } else {
      for (final h in homework.take(15)) {
        if (h is! Map) continue;
        final title = h['title'] ?? 'Ödev';
        final skill = h['skill'] ?? '';
        final done = (h['completedStudentIds'] as List?)?.length ?? 0;
        final assigned = (h['studentIds'] as List?)?.length ?? 0;
        buf.writeln('  • $title ($skill) — tamamlayan: $done/$assigned');
      }
    }

    buf
      ..writeln('')
      ..writeln('— Son denemeler (${recent.length}) —');
    if (recent.isEmpty) {
      buf.writeln('Kayıt yok');
    } else {
      for (final a in recent.take(15)) {
        if (a is! Map) continue;
        final ok = a['correct'] == true ? '✓' : '✗';
        final when = '${a['attemptedAt'] ?? ''}'.split('T').first;
        buf.writeln(
          '  $ok ${a['skill']}/${a['category']} · ${a['difficulty']} · $when',
        );
      }
    }

    buf
      ..writeln('')
      ..writeln(
        'Tam ham veri için “JSON kopyala” seçeneğini kullanın.',
      );
    return buf.toString().trim();
  }

  Future<void> _export() async {
    if (!mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final textTheme = Theme.of(ctx).textTheme;
        Widget option({
          required IconData icon,
          required Color iconBg,
          required String title,
          required String subtitle,
          required String value,
        }) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.pop(ctx, value),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8ECF4)),
                    boxShadow: LulunaShadows.subtle,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(icon, color: LulunaColors.button, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: LulunaColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: textTheme.bodySmall?.copyWith(
                                color: LulunaColors.onSurfaceVariant,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF94A3B8),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FC),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: LulunaShadows.card,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
                    const SizedBox(height: 14),
                    Text(
                      'Veriyi dışa aktar',
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: LulunaColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Nasıl almak istediğini seç',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: LulunaColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    option(
                      icon: Icons.notes_rounded,
                      iconBg: const Color(0xFFE8ECFB),
                      title: 'Özet metin kopyala',
                      subtitle: 'İlerleme, beceri ve son denemeler',
                      value: 'summary',
                    ),
                    option(
                      icon: Icons.data_object_rounded,
                      iconBg: const Color(0xFFEEF4FF),
                      title: 'JSON kopyala',
                      subtitle: 'Tüm ham kayıtlar — panoya kopyalanır',
                      value: 'json',
                    ),
                    option(
                      icon: Icons.ios_share_rounded,
                      iconBg: const Color(0xFFE6F7F1),
                      title: 'Paylaş',
                      subtitle: 'Ayrıntılı özeti başka uygulamaya gönder',
                      value: 'share',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    if (choice == null || !mounted) return;

    final payload = _exportPayload();
    final summary = _exportSummaryText(payload);
    final json = const JsonEncoder.withIndent('  ').convert(payload);

    switch (choice) {
      case 'summary':
        await Clipboard.setData(ClipboardData(text: summary));
        if (!mounted) return;
        showLulunaSnack(
          context,
          message: 'Özet panoya kopyalandı',
          icon: Icons.content_copy_rounded,
        );
      case 'json':
        await Clipboard.setData(ClipboardData(text: json));
        if (!mounted) return;
        showLulunaSnack(
          context,
          message: 'JSON panoya kopyalandı',
          icon: Icons.content_copy_rounded,
        );
      case 'share':
        await SharePlus.instance.share(
          ShareParams(
            text: summary,
            subject: 'LuLuna veri özeti',
          ),
        );
    }
  }

  Future<void> _delete() async {
    final ok = await showLulunaConfirmDialog(
      context,
      title: 'Hesap Silinsin mi?',
      body:
          'Hesabınız ve bu cihazdaki oturum / profil silinir. '
          'Bu işlem geri alınamaz.',
      confirmLabel: 'Hesabı Sil',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(authStateProvider.notifier).deleteAccount();
      await ref.read(familySessionRepositoryProvider).clearPin();
      await ref
          .read(familySurfaceProvider.notifier)
          .setSurface(FamilySurface.parent);
      await ref.read(appStateProvider.notifier).reset();
      ref.read(assignmentRefreshProvider.notifier).bump();
      ref.read(analyticsRefreshProvider.notifier).bump();
      if (!mounted) return;
      context.go('/auth');
    } catch (_) {
      if (!mounted) return;
      showLulunaSnack(
        context,
        message: AuthErrorMapper.accountDeleteFailed,
        icon: Icons.error_outline_rounded,
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    final role = ref.read(appStateProvider).role;
    final ok = await showLulunaLogoutDialog(
      context,
      body: _logoutBody(role),
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(familySessionRepositoryProvider).clearPin();
      await ref
          .read(familySurfaceProvider.notifier)
          .setSurface(FamilySurface.parent);
      await ref.read(authStateProvider.notifier).signOut();
      await ref.read(appStateProvider.notifier).reset();
      ref.read(loginPathProvider.notifier).clear();
    } catch (_) {
      // Yine de auth ekranına çık.
    }
    if (mounted) context.go('/auth');
  }

  Future<void> _copyContact() async {
    await Clipboard.setData(const ClipboardData(text: _contactEmail));
    if (!mounted) return;
    showLulunaSnack(
      context,
      message: 'E-posta panoya kopyalandı',
      icon: Icons.content_copy_rounded,
    );
  }

  Future<void> _openExternalUrl(String url, {required String failMessage}) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        showLulunaSnack(
          context,
          message: failMessage,
          icon: Icons.link_off_rounded,
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      showLulunaSnack(
        context,
        message: failMessage,
        icon: Icons.link_off_rounded,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final app = ref.watch(appStateProvider);
    final student = ref.watch(currentStudentProfileProvider).asData?.value;
    final textTheme = Theme.of(context).textTheme;
    final role = app.role;
    final name = auth?.displayName?.trim().isNotEmpty == true
        ? auth!.displayName!.trim()
        : student?.name.trim();
    final headline = (name == null || name.isEmpty) ? 'Hesap' : name;
    final childName = app.profile?.name.trim();
    final hasFamilyPin =
        role == UserRole.parent &&
            ref.watch(familySessionRepositoryProvider).hasPin;
    final meta = [
      if (role != null) role.label,
      if (auth?.email != null && auth!.email.isNotEmpty) auth.email,
    ].join(' · ');

    return EducationChromeScaffold(
      title: 'Profil',
      pinHeader: false,
      onBack: () => lulunaGoBack(
        context,
        fallbackLocation: _homeFor(role),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          _ProfileHeader(
            name: headline,
            meta: meta,
            childLabel: role == UserRole.parent &&
                    childName != null &&
                    childName.isNotEmpty
                ? 'Çocuk: $childName'
                : null,
          ),
          const SizedBox(height: 28),
          _SectionLabel(label: 'Ayarlar'),
          _SettingsBlock(
            children: [
              _ExpandRow(
                title: 'Erişilebilirlik',
                icon: Icons.settings_accessibility,
                expanded: _accessOpen,
                onToggle: () => setState(() => _accessOpen = !_accessOpen),
                child: const EducationAccessibilityControls(),
              ),
              _ExpandRow(
                title: 'Bildirimler',
                icon: Icons.notifications_outlined,
                expanded: _notifOpen,
                onToggle: () => setState(() => _notifOpen = !_notifOpen),
                child: const NotificationControls(),
              ),
              _ExpandRow(
                title: 'İzinler',
                icon: Icons.tune_rounded,
                expanded: _permOpen,
                onToggle: () => setState(() => _permOpen = !_permOpen),
                showDivider: false,
                child: const _PermissionsBody(),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _SectionLabel(label: 'Hesap'),
          _SettingsBlock(
            children: [
              if (role == UserRole.parent) ...[
                _NavRow(
                  title: 'Veli Kodu',
                  trailingText: hasFamilyPin ? 'Değiştir' : 'Belirle',
                  icon: Icons.lock_outline_rounded,
                  onTap: () async {
                    await showFamilyPinSheet(
                      context,
                      mode: hasFamilyPin
                          ? FamilyPinMode.change
                          : FamilyPinMode.create,
                    );
                    if (mounted) setState(() {});
                  },
                ),
                _NavRow(
                  title: 'Çocuk Profili',
                  trailingText: childName != null && childName.isNotEmpty
                      ? childName
                      : null,
                  icon: Icons.face_rounded,
                  onTap: () => context.push('/onboarding/profile'),
                ),
                if (AppFeatures.enableTeacher)
                  _NavRow(
                    title: 'Öğretmen Davet Kodu',
                    icon: Icons.key_rounded,
                    onTap: () => showParentInviteCodeSheet(context: context),
                  ),
                if (pilotConsentRequired())
                  _NavRow(
                    title: 'Pilot Uygulama Rızası',
                    icon: Icons.verified_user_outlined,
                    onTap: () => context.push('/onboarding/pilot-consent'),
                  ),
              ],
              _ExpandRow(
                title: 'Hesap ve Veri',
                icon: Icons.manage_accounts_outlined,
                expanded: _dataOpen,
                onToggle: () => setState(() => _dataOpen = !_dataOpen),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Verinizi dışa aktarabilir veya hesabı silebilirsiniz.',
                      style: textTheme.bodySmall?.copyWith(
                        color: LulunaColors.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _SoftActionRow(
                      icon: Icons.privacy_tip_outlined,
                      label: 'Gizlilik Politikası',
                      onTap: () => _openExternalUrl(
                        Env.privacyPolicyUrl,
                        failMessage: 'Gizlilik sayfası açılamadı.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SoftActionRow(
                      icon: Icons.file_download_outlined,
                      label: 'Veriyi Dışa Aktar',
                      onTap: _busy ? null : _export,
                    ),
                    const SizedBox(height: 8),
                    _SoftActionRow(
                      icon: Icons.delete_outline,
                      label: 'Hesabı Sil',
                      destructive: true,
                      onTap: _busy ? null : _delete,
                    ),
                  ],
                ),
              ),
              _ExpandRow(
                title: 'İletişim',
                icon: Icons.mail_outline_rounded,
                expanded: _contactOpen,
                onToggle: () => setState(() => _contactOpen = !_contactOpen),
                showDivider: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Sorun veya önerin için yazabilirsin.',
                      style: textTheme.bodySmall?.copyWith(
                        color: LulunaColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F3FF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _contactEmail,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: LulunaColors.button,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _SoftActionRow(
                      icon: Icons.copy_rounded,
                      label: 'Adresi Kopyala',
                      onTap: _copyContact,
                    ),
                  ],
                ),
              ),
              _NavRow(
                title: 'Web Sitesi',
                icon: Icons.language_rounded,
                onTap: () => _openExternalUrl(
                  Env.websiteUrl,
                  failMessage: 'Web sitesi açılamadı.',
                ),
              ),
              _NavRow(
                title: 'Bizi Değerlendir',
                icon: Icons.star_rounded,
                showDivider: false,
                onTap: () => showLuLunaFeedbackSheet(context),
              ),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _logout,
              style: FilledButton.styleFrom(
                backgroundColor: LulunaColors.error,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    LulunaColors.error.withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              icon: const Icon(Icons.logout_rounded, size: 22),
              label: const Text('Çıkış Yap'),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'LuLuna $_appVersion',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: LulunaColors.onSurfaceVariant,
            ),
          ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.meta,
    this.childLabel,
  });

  final String name;
  final String meta;
  final String? childLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        const EducationModuleIcon(
          icon: Icons.person_outline_rounded,
          size: 88,
          background: Color(0xFFD8E2FF),
          foreground: LulunaColors.button,
          radius: 28,
        ),
        const SizedBox(height: 14),
        Text(
          name,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: LulunaColors.onSurface,
          ),
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            meta,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              color: LulunaColors.onSurfaceVariant,
            ),
          ),
        ],
        if (childLabel != null) ...[
          const SizedBox(height: 6),
          Text(
            childLabel!,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: LulunaColors.onSurface,
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: LulunaColors.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _SettingsBlock extends StatelessWidget {
  const _SettingsBlock({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: LulunaColors.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Column(children: children),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.title,
    required this.icon,
    required this.onTap,
    this.trailingText,
    this.showDivider = true,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final String? trailingText;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 24, color: LulunaColors.button),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                ),
                if (trailingText != null) ...[
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      trailingText!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: textTheme.bodyMedium?.copyWith(
                        color: LulunaColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                const Icon(
                  Icons.chevron_right_rounded,
                  color: LulunaColors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 52,
            color: LulunaColors.outlineVariant.withValues(alpha: 0.45),
          ),
      ],
    );
  }
}

class _ExpandRow extends StatelessWidget {
  const _ExpandRow({
    required this.title,
    required this.icon,
    required this.expanded,
    required this.onToggle,
    required this.child,
    this.showDivider = true,
  });

  final String title;
  final IconData icon;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 24, color: LulunaColors.button),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                ),
                Icon(
                  expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: LulunaColors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        ClipRect(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                    child: child,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 52,
            color: LulunaColors.outlineVariant.withValues(alpha: 0.45),
          ),
      ],
    );
  }
}

class _SoftActionRow extends StatelessWidget {
  const _SoftActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final fg = destructive ? LulunaColors.error : LulunaColors.button;
    final bg = destructive
        ? LulunaColors.errorContainer.withValues(alpha: 0.55)
        : const Color(0xFFF0F3FF);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 22, color: fg),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: fg.withValues(alpha: 0.7)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionsBody extends ConsumerWidget {
  const _PermissionsBody();

  String _label(PermissionStatus status) {
    if (status.isGranted || status.isLimited || status.isProvisional) {
      return 'Açık';
    }
    return 'Kapalı';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return FutureBuilder<PermissionSnapshot>(
      future: ref.read(permissionsServiceProvider).current(),
      builder: (context, snap) {
        final data = snap.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PermissionRow(
              label: 'Mikrofon',
              value: data == null ? '…' : _label(data.microphone),
            ),
            _PermissionRow(
              label: 'Bildirim',
              value: data == null ? '…' : _label(data.notification),
            ),
            _PermissionRow(
              label: 'Kamera',
              value: data == null ? '…' : _label(data.camera),
              showDivider: false,
            ),
            const SizedBox(height: 12),
            Text(
              'Sesli yönerge için mikrofon, hatırlatmalar için bildirim. '
              'Kamera isteğe bağlıdır.',
              style: textTheme.bodySmall?.copyWith(
                color: LulunaColors.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            _SoftActionRow(
              icon: Icons.settings_outlined,
              label: 'Cihaz Ayarlarını Aç',
              onTap: () => openAppSettings(),
            ),
          ],
        );
      },
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final open = value == 'Açık';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: LulunaColors.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: open
                      ? const Color(0xFFD8E2FF)
                      : const Color(0xFFF0F3FF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  value,
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: open
                        ? LulunaColors.button
                        : LulunaColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            color: LulunaColors.outlineVariant.withValues(alpha: 0.4),
          ),
      ],
    );
  }
}
