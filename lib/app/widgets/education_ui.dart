import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import '../theme.dart';
import '../../core/env.dart';
import '../../data/models/skill_level.dart';
import '../../data/providers.dart';
import 'luluna_ui.dart';

/// Büyük dokunma alanı — Stitch soft teal card rows.
class EducationBigTile extends StatelessWidget {
  const EducationBigTile({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.leading,
    this.trailing,
    this.semanticLabel,
    this.minHeight = 72,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback onTap;
  final String? semanticLabel;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: semanticLabel ?? title,
      child: LulunaBouncyTap(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: LulunaColors.surfaceContainerLowest,
            borderRadius: LulunaRadius.cardBorder,
            border: Border.all(
              color: LulunaColors.outlineVariant.withValues(alpha: 0.3),
            ),
            boxShadow: LulunaShadows.card,
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: LulunaColors.onSurface,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: LulunaColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Ana sayfada tek büyük giriş alanı (Stitch portal kartı).
class EducationHeroArea extends StatelessWidget {
  const EducationHeroArea({
    super.key,
    required this.title,
    this.onTap,
    this.subtitle,
    this.icon = Icons.auto_stories_outlined,
    this.iconBackground,
    this.iconColor,
    this.ctaLabel,
    this.ctaIcon,
    this.semanticLabel,
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Color? iconBackground;
  final Color? iconColor;
  final String? ctaLabel;
  final IconData? ctaIcon;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final minHeight = compact ? 118.0 : 180.0;
    final iconSize = compact ? 48.0 : 80.0;
    final card = Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      padding: compact
          ? const EdgeInsets.fromLTRB(16, 14, 16, 14)
          : const EdgeInsets.fromLTRB(24, 24, 24, 22),
      child: Stack(
        children: [
          SizedBox(
            width: double.infinity,
            child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              EducationModuleIcon(
                icon: icon,
                size: iconSize,
                background: iconBackground ?? const Color(0xFFD8E2FF),
                foreground: iconColor ?? LulunaColors.primaryContainer,
                radius: compact ? 14 : 20,
              ),
              SizedBox(height: compact ? 8 : 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  fontSize: compact ? 18 : 22,
                  height: compact ? 24 / 18 : 30 / 22,
                  fontWeight: FontWeight.w600,
                  color: LulunaColors.onSurface,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(
                    fontSize: compact ? 14 : 16,
                    height: compact ? 20 / 14 : 26 / 16,
                    color: LulunaColors.onSurfaceVariant,
                  ),
                ),
              ],
              if (ctaLabel != null && ctaLabel!.isNotEmpty) ...[
                const SizedBox(height: 14),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8E2FF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          ctaIcon ?? Icons.arrow_forward,
                          size: 18,
                          color: LulunaColors.button,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          ctaLabel!,
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: LulunaColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
            ),
          ),
          if (onTap != null)
            const Positioned(
              top: -8,
              right: -8,
              child: LulunaForwardArrow(),
            ),
        ],
      ),
    );

    final accent = iconColor ?? LulunaColors.button;
    final shell = DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: LulunaRadius.cardLargeBorder,
        border: Border.all(
          color: accent.withValues(alpha: 0.20),
          width: 1.2,
        ),
        boxShadow: LulunaShadows.hero,
      ),
      child: card,
    );

    if (onTap == null) {
      return Semantics(label: semanticLabel ?? title, child: shell);
    }
    return Semantics(
      button: true,
      label: semanticLabel ?? title,
      child: LulunaBouncyTap(
        onTap: onTap,
        child: shell,
      ),
    );
  }
}

/// Kart sağ ok animasyonu (öğrenci / öğretmen panelleri).
class LulunaForwardArrow extends StatelessWidget {
  const LulunaForwardArrow({
    super.key,
    this.size = 60,
    this.color,
  });

  final double size;
  /// Verilirse Lottie stroke bu renge boyanır.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final arrow = Lottie.asset(
      'assets/animation/White Right Arrow.json',
      fit: BoxFit.contain,
      repeat: true,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.chevron_right_rounded,
        size: size * 0.7,
        color: color ?? LulunaColors.onSurfaceVariant,
      ),
    );
    return SizedBox(
      width: size,
      height: size,
      child: color == null
          ? arrow
          : ColorFiltered(
              colorFilter: ColorFilter.mode(color!, BlendMode.srcIn),
              child: arrow,
            ),
    );
  }
}

/// İki sütun kare kategori kartı.
class EducationSquareTile extends StatelessWidget {
  const EducationSquareTile({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.chipLabel,
    this.iconBackground,
    this.iconColor,
    this.semanticLabel,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final String? chipLabel;
  final Color? iconBackground;
  final Color? iconColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = iconColor ?? LulunaColors.primary;
    return Semantics(
      button: true,
      label: semanticLabel ?? title,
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
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EducationModuleIcon(
                      icon: icon,
                      size: 64,
                      background: iconBackground,
                      foreground: iconColor,
                      radius: 20,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: LulunaColors.onSurface,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          height: 1.25,
                          color: LulunaColors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (chipLabel != null && chipLabel!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          chipLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: const Color(0xFF94A3B8),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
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

/// Beceri seviyesi etiketi (Kolay / Orta / Zor) — Stitch pill chips.
class SkillTierChip extends StatelessWidget {
  const SkillTierChip({super.key, required this.tier});

  final SkillTier tier;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, bordered) = switch (tier) {
      SkillTier.easy => (
          LulunaColors.secondaryContainer,
          LulunaColors.onSecondaryContainer,
          false,
        ),
      SkillTier.medium => (
          LulunaColors.surfaceContainer,
          LulunaColors.onSurfaceVariant,
          true,
        ),
      SkillTier.hard => (
          LulunaColors.primaryContainer,
          LulunaColors.onPrimary,
          false,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: bordered
            ? Border.all(
                color: LulunaColors.outlineVariant.withValues(alpha: 0.5),
              )
            : null,
      ),
      child: Text(
        tier.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w500,
            ),
      ),
    );
  }
}

/// Modül ikon kutusu — Stitch rounded square cyan.
class EducationModuleIcon extends StatelessWidget {
  const EducationModuleIcon({
    super.key,
    required this.icon,
    this.size = 56,
    this.background,
    this.foreground,
    this.radius,
  });

  final IconData icon;
  final double size;
  final Color? background;
  final Color? foreground;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? LulunaColors.secondaryContainer,
        borderRadius: BorderRadius.circular(radius ?? 12),
      ),
      child: Icon(
        icon,
        size: size * 0.52,
        color: foreground ?? LulunaColors.onSecondaryContainer,
      ),
    );
  }
}

/// Boş / henüz hazır değil durumları.
class EducationStatusPanel extends StatelessWidget {
  const EducationStatusPanel({
    super.key,
    required this.title,
    required this.body,
    this.icon = Icons.info_outline,
  });

  final String title;
  final String body;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: LulunaColors.outlineVariant.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: LulunaColors.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EducationModuleIcon(icon: icon, size: 56),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: LulunaColors.onSurfaceVariant,
                  height: 1.45,
                ),
          ),
        ],
      ),
    );
  }
}

/// Oturum / diyalog sonu — çocuk dostu kutlama (yüzde / başarı skoru yok).
///
/// [scorePercent] ve deneme sayıları yalnızca yıldız / efor dili için kullanılır;
/// ekranda ham başarı oranı gösterilmez (veli raporunda kalır).
class EducationCelebrationPage extends StatelessWidget {
  const EducationCelebrationPage({
    super.key,
    this.headline,
    this.subtitle,
    required this.correctCount,
    required this.total,
    required this.wrongCount,
    required this.scorePercent,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.midAction,
    this.footer,
    this.showTodayBadge = true,
  });

  final String? headline;
  final String? subtitle;
  final int correctCount;
  final int total;
  final int wrongCount;
  final double scorePercent;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Widget? midAction;
  final Widget? footer;
  final bool showTodayBadge;

  /// Tamamlama her zaman en az 1 yıldız; ilk deneme kalitesine göre 2–3.
  int get _stars {
    if (wrongCount <= 0 || scorePercent >= 90) return 3;
    if (scorePercent >= 50) return 2;
    return 1;
  }

  String get _defaultHeadline => switch (_stars) {
        3 => 'Süpersin!',
        2 => 'Harikasın!',
        _ => 'Harikasın!',
      };

  String get _defaultSubtitle {
    if (wrongCount <= 0) return 'İlk denemede hepsini bildin!';
    return 'Bazı soruları tekrar ettin, aferin!';
  }

  String get _completedLine {
    if (total <= 0) return 'Bu turu bitirdin.';
    if (total == 1) return '1 soruyu bitirdin.';
    return '$total soruyu bitirdin.';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasActions = onPrimary != null || onSecondary != null;
    final title = headline?.trim().isNotEmpty == true
        ? headline!.trim()
        : _defaultHeadline;
    final support = subtitle?.trim().isNotEmpty == true
        ? subtitle!.trim()
        : _defaultSubtitle;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 280,
                  height: 280,
                  child: Lottie.asset(
                    'assets/animation/winner.json',
                    fit: BoxFit.contain,
                    repeat: false,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.check_rounded,
                      size: 64,
                      color: LulunaColors.button,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: LulunaColors.onSurface,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  support,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    color: LulunaColors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: LulunaRadius.cardBorder,
                    border: Border.all(
                      color: const Color(0xFFFDE68A).withValues(alpha: 0.85),
                    ),
                    boxShadow: LulunaShadows.card,
                  ),
                  child: Column(
                    children: [
                      Text(
                        _completedLine,
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: LulunaColors.onSurface,
                        ),
                      ),
                      if (showTodayBadge) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF4FF),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: LulunaColors.button.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Text(
                            'Bugün +1 etkinlik',
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: LulunaColors.button,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (midAction != null) ...[
                  const SizedBox(height: 16),
                  midAction!,
                ],
                if (footer != null) ...[
                  const SizedBox(height: 16),
                  footer!,
                ],
              ],
            ),
          ),
          if (hasActions) ...[
            if (onPrimary != null && primaryLabel != null)
              LulunaPrimaryButton(label: primaryLabel!, onPressed: onPrimary),
            if (onPrimary != null && onSecondary != null)
              const SizedBox(height: 12),
            if (onSecondary != null && secondaryLabel != null)
              LulunaSecondaryButton(
                label: secondaryLabel!,
                onPressed: onSecondary,
              ),
          ],
        ],
      ),
    );
  }
}

/// Sesli yönerge durumu — TTS açıksa kullanıcıya net bilgi.
class VoiceGuidanceHint extends StatelessWidget {
  const VoiceGuidanceHint({super.key, required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: enabled
          ? 'Sesli Yönergeler Açık'
          : 'Sesli Yönergeler Kapalı',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: LulunaColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                enabled ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                size: 18,
                color: LulunaColors.onSurface,
              ),
              const SizedBox(width: 8),
              Text(
                enabled ? 'Sesli Yönerge Açık' : 'Sesli Yönerge Kapalı',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: LulunaColors.onSurface,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mikrofon STT yerine demo/mock kullanıldığında gösterilir.
class DemoSpeechBanner extends StatelessWidget {
  const DemoSpeechBanner({
    super.key,
    this.message =
        'Mikrofon kullanılamıyor. Örnek kelimelerle ilerlenir — '
        'gerçek konuşma değerlendirmesi yapılmaz.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LulunaColors.syncBanner,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline,
              color: LulunaColors.primary,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: LulunaColors.onSurface,
                      height: 1.35,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Erişilebilirlik tercihlerini MediaQuery + (yüksek kontrastta) Theme ile uygular.
class EducationAccessibilityScope extends StatelessWidget {
  const EducationAccessibilityScope({
    super.key,
    required this.textScale,
    required this.highContrast,
    required this.child,
  });

  final double textScale;
  final bool highContrast;
  final Widget child;

  static const _hcOnSurface = Color(0xFF000000);
  static const _hcPrimary = Color(0xFF002F36);
  static const _hcSurface = Color(0xFFFFFFFF);
  static const _hcOutline = Color(0xFF1A1A1A);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final scaled = mq.copyWith(
      textScaler: TextScaler.linear(
        (mq.textScaler.scale(1) * textScale).clamp(0.9, 1.6),
      ),
      boldText: highContrast || mq.boldText,
    );
    Widget result = MediaQuery(data: scaled, child: child);
    if (highContrast) {
      final base = Theme.of(context);
      result = Theme(
        data: base.copyWith(
          scaffoldBackgroundColor: _hcSurface,
          colorScheme: base.colorScheme.copyWith(
            brightness: Brightness.light,
            primary: _hcPrimary,
            onPrimary: _hcSurface,
            surface: _hcSurface,
            onSurface: _hcOnSurface,
            onSurfaceVariant: _hcOnSurface,
            outline: _hcOutline,
            outlineVariant: const Color(0xFF444444),
            surfaceContainerLowest: _hcSurface,
            surfaceContainerLow: const Color(0xFFF2F2F2),
            surfaceContainer: const Color(0xFFE8E8E8),
            surfaceContainerHigh: const Color(0xFFDEDEDE),
            surfaceContainerHighest: const Color(0xFFD0D0D0),
            secondary: _hcPrimary,
            onSecondary: _hcSurface,
            secondaryContainer: const Color(0xFFD9DCF0),
            onSecondaryContainer: _hcPrimary,
            error: const Color(0xFFB00020),
          ),
          textTheme: base.textTheme.apply(
            bodyColor: _hcOnSurface,
            displayColor: _hcPrimary,
          ),
          appBarTheme: base.appBarTheme.copyWith(
            backgroundColor: _hcSurface,
            foregroundColor: _hcOnSurface,
            titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
              color: _hcPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          cardTheme: base.cardTheme.copyWith(
            color: _hcSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: _hcOutline, width: 1.5),
            ),
          ),
          dividerTheme: const DividerThemeData(
            color: _hcOutline,
            thickness: 1.5,
          ),
        ),
        // Atmosferik gradient’i yüksek kontrastta kapatır.
        child: ColoredBox(color: _hcSurface, child: result),
      );
    }
    return result;
  }
}

/// Öğrenci oyun / hub ekranlarını erişilebilirlik ayarlarıyla sarar.
class WithEducationAccessibility extends ConsumerWidget {
  const WithEducationAccessibility({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(educationAccessibilityProvider);
    return EducationAccessibilityScope(
      textScale: a.textScaleFactor,
      highContrast: a.highContrast,
      child: child,
    );
  }
}

/// Bulut yokken görünen demo modu rozeti (Gün 6.5).
/// Dokununca bilinen kısıtlar ekranına gider (Gün 7.2).
class DemoModeBadge extends StatelessWidget {
  const DemoModeBadge({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

/// Çevrimdışı / bağlantı yok uyarısı.
class OfflineStatusBanner extends ConsumerWidget {
  const OfflineStatusBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(connectivityOnlineProvider).asData?.value;
    if (online != false) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: LulunaColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.wifi_off, color: LulunaColors.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Çevrimdışı — yerel içerikler çalışır; AI / bulut senkronu beklemede.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: LulunaColors.onSurface,
                        height: 1.35,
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
