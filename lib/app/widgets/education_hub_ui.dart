import 'package:flutter/material.dart';

import '../theme.dart';
import 'education_ui.dart';
import 'luluna_ui.dart';

/// Stitch matematik alt kategori paleti — diğer hub’larda sırayla döner.
class EducationAccent {
  const EducationAccent({
    required this.background,
    required this.foreground,
    required this.chipBackground,
  });

  final Color background;
  final Color foreground;
  final Color chipBackground;

  static const indigo = EducationAccent(
    background: Color(0xFFEEF4FF),
    foreground: Color(0xFF5B6FC4),
    chipBackground: Color(0xFFE8F0FE),
  );
  static const emerald = EducationAccent(
    background: Color(0xFFE8F8F3),
    foreground: Color(0xFF047857),
    chipBackground: Color(0xFFECFDF5),
  );
  static const amber = EducationAccent(
    background: Color(0xFFFFF5EB),
    foreground: Color(0xFFD97706),
    chipBackground: Color(0xFFFFFBEB),
  );
  static const purple = EducationAccent(
    background: Color(0xFFF4F1FF),
    foreground: Color(0xFF7C3AED),
    chipBackground: Color(0xFFF5F3FF),
  );
  static const cyan = EducationAccent(
    background: Color(0xFFEAF8FC),
    foreground: Color(0xFF0891B2),
    chipBackground: Color(0xFFECFEFF),
  );
  static const rose = EducationAccent(
    background: Color(0xFFFFF0F2),
    foreground: Color(0xFFE11D48),
    chipBackground: Color(0xFFFFF1F2),
  );

  static const palette = <EducationAccent>[
    indigo,
    emerald,
    amber,
    purple,
    cyan,
    rose,
  ];

  static EducationAccent at(int index) => palette[index % palette.length];
}

/// Soru metni (sol) + “Soru 1 / 4” sayacı (sağ) — tüm soru sayfalarında ortak.
class EducationPromptHeader extends StatelessWidget {
  const EducationPromptHeader({
    super.key,
    required this.title,
    required this.progressLabel,
    this.titleStyle,
    this.maxLines = 2,
  });

  final String title;
  final String progressLabel;
  final TextStyle? titleStyle;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: titleStyle ??
                theme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: LulunaColors.onSurface,
                ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          progressLabel,
          style: theme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: LulunaColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class EducationRoundIconButton extends StatelessWidget {
  const EducationRoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      shadowColor: const Color(0x0A000000),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEDF1F5)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: LulunaColors.primary),
          ),
        ),
      ),
    );
  }
}

class EducationRoundMenuButton<T> extends StatelessWidget {
  const EducationRoundMenuButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.itemBuilder,
    required this.onSelected,
    this.initialValue,
  });

  final IconData icon;
  final String tooltip;
  final PopupMenuItemBuilder<T> itemBuilder;
  final ValueChanged<T> onSelected;
  final T? initialValue;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      shadowColor: const Color(0x0A000000),
      borderRadius: BorderRadius.circular(16),
      child: PopupMenuButton<T>(
        tooltip: tooltip,
        initialValue: initialValue,
        onSelected: onSelected,
        itemBuilder: itemBuilder,
        padding: EdgeInsets.zero,
        offset: const Offset(0, 48),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDF1F5)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: 20, color: LulunaColors.primary),
        ),
      ),
    );
  }
}

class EducationHeaderActions extends StatelessWidget {
  const EducationHeaderActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          children[i],
        ],
      ],
    );
  }
}

class EducationHubHeader extends StatelessWidget {
  const EducationHubHeader({
    super.key,
    required this.title,
    this.onBack,
    this.onVoice,
    this.trailing,
    this.leadingIcon = Icons.arrow_back_ios_new,
    this.leadingTooltip = 'Geri',
    this.topPadding = 8,
  });

  final String title;
  final VoidCallback? onBack;
  final VoidCallback? onVoice;
  final Widget? trailing;
  final IconData leadingIcon;
  final String leadingTooltip;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final right = trailing ??
        (onVoice != null
            ? EducationRoundIconButton(
                tooltip: 'Sesli Yardım',
                icon: Icons.volume_up_outlined,
                onPressed: onVoice!,
              )
            : const SizedBox(width: 44, height: 44));

    return Padding(
      padding: EdgeInsets.fromLTRB(20, topPadding, 20, 8),
      child: Row(
        children: [
          if (onBack != null)
            EducationRoundIconButton(
              tooltip: leadingTooltip,
              icon: leadingIcon,
              onPressed: onBack!,
            )
          else
            const SizedBox(width: 44, height: 44),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: LulunaColors.onSurface,
              ),
            ),
          ),
          right,
        ],
      ),
    );
  }
}

class EducationHubIntro extends StatelessWidget {
  const EducationHubIntro({
    super.key,
    required this.headline,
    this.subtitle,
    this.pillLabel,
    this.showCheck = true,
  });

  final String headline;
  final String? subtitle;
  final String? pillLabel;
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pillLabel != null && pillLabel!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEBF0FF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFF5B6FC4),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    pillLabel!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: Color(0xFF5B6FC4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            headline,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 26,
              height: 32 / 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: LulunaColors.onSurface,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showCheck) ...[
                  Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: const BoxDecoration(
                      color: Color(0xFFD1FAE5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 10,
                      color: Color(0xFF059669),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    subtitle!,
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF5A6265),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class EducationCategoryRow extends StatelessWidget {
  const EducationCategoryRow({
    super.key,
    required this.title,
    required this.onTap,
    required this.icon,
    this.accent,
    this.meta,
    this.tag,
    this.chipLabel,
  });

  final String title;
  final VoidCallback onTap;
  final IconData icon;
  final EducationAccent? accent;
  final String? meta;
  final String? tag;
  final String? chipLabel;

  @override
  Widget build(BuildContext context) {
    final colors = accent ?? EducationAccent.indigo;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: title,
      child: LulunaBouncyTap(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: LulunaRadius.cardBorder,
            border: Border.all(
              color: colors.foreground.withValues(alpha: 0.20),
              width: 1.2,
            ),
            boxShadow: LulunaShadows.card,
          ),
            child: Row(
              children: [
                EducationModuleIcon(
                  icon: icon,
                  size: 54,
                  background: colors.background,
                  foreground: colors.foreground,
                  radius: 16,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: LulunaColors.onSurface,
                        ),
                      ),
                      if ((meta != null && meta!.isNotEmpty) ||
                          (tag != null && tag!.isNotEmpty)) ...[
                        const SizedBox(height: 2),
                        Text.rich(
                          TextSpan(
                            children: [
                              if (meta != null && meta!.isNotEmpty)
                                TextSpan(
                                  text: meta,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF5A6265),
                                  ),
                                ),
                              if (meta != null &&
                                  meta!.isNotEmpty &&
                                  tag != null &&
                                  tag!.isNotEmpty)
                                const TextSpan(
                                  text: '  ·  ',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFFCBD5E1),
                                  ),
                                ),
                              if (tag != null && tag!.isNotEmpty)
                                TextSpan(
                                  text: tag,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: colors.foreground,
                                  ),
                                ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (chipLabel != null && chipLabel!.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.chipBackground,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      chipLabel!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.foreground,
                      ),
                    ),
                  ),
                ],
                LulunaForwardArrow(
                  size: 44,
                  color: colors.foreground,
                ),
              ],
            ),
          ),
        ),
      );
  }
}

/// Atmosferik zemin + yuvarlak geri + başlık — form, oyun ve araç ekranları.
class EducationChromeScaffold extends StatelessWidget {
  const EducationChromeScaffold({
    super.key,
    required this.title,
    this.onBack,
    required this.body,
    this.onVoice,
    this.trailing,
    this.leadingIcon = Icons.arrow_back_ios_new,
    this.leadingTooltip = 'Geri',
    this.bottomBar,
    this.floatingActionButton,
    this.wrapAccessibility = true,
    this.headerTopPadding = 8,
    /// false: başlık body ile birlikte kayar (giriş / form ekranları).
    this.pinHeader = true,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget body;
  final VoidCallback? onVoice;
  final Widget? trailing;
  final IconData leadingIcon;
  final String leadingTooltip;
  final Widget? bottomBar;
  final Widget? floatingActionButton;
  final bool wrapAccessibility;
  final double headerTopPadding;
  final bool pinHeader;

  @override
  Widget build(BuildContext context) {
    final header = EducationHubHeader(
      title: title,
      onBack: onBack,
      onVoice: onVoice,
      trailing: trailing,
      leadingIcon: leadingIcon,
      leadingTooltip: leadingTooltip,
      topPadding: headerTopPadding,
    );
    final scaffold = Scaffold(
      floatingActionButton: floatingActionButton,
      body: LulunaAtmosphericBackground(
        studentHome: true,
        child: SafeArea(
          child: pinHeader
              ? Column(
                  children: [
                    header,
                    Expanded(child: body),
                    ?bottomBar,
                  ],
                )
              : Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            header,
                            body,
                          ],
                        ),
                      ),
                    ),
                    ?bottomBar,
                  ],
                ),
        ),
      ),
    );
    if (!wrapAccessibility) return scaffold;
    return WithEducationAccessibility(child: scaffold);
  }
}

/// Öğrenci kategori / seçim hub’ları için ortak iskelet.
class EducationHubPage extends StatelessWidget {
  const EducationHubPage({
    super.key,
    required this.title,
    required this.onBack,
    required this.children,
    this.onVoice,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback? onVoice;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return EducationChromeScaffold(
      title: title,
      onBack: onBack,
      onVoice: onVoice,
      pinHeader: false,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
