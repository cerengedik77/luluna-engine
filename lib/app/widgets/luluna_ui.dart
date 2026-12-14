import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme.dart';

/// Luluna ay/marka logosu (Stitch crescent).
class LulunaLogo extends StatelessWidget {
  const LulunaLogo({super.key, this.size = 88});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: LulunaColors.button,
        borderRadius: BorderRadius.circular(size * 0.25),
        boxShadow: [
          BoxShadow(
            color: LulunaColors.button.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        Icons.bedtime,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

/// Stitch choose / karşılama — lacivert kare + SVG hilal.
class LulunaMoonMark extends StatelessWidget {
  const LulunaMoonMark({super.key, this.size = 96});

  final double size;

  static const _moonSvg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
      '<path fill="#FFFFFF" d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    final radius = size * (30 / 96);
    final moon = size * 0.5;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF253974), Color(0xFF16234D)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0x59233876),
            blurRadius: size * 0.29,
            offset: Offset(0, size * 0.125),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [Color(0x1AFFFFFF), Color(0x00FFFFFF)],
                ),
              ),
              child: SizedBox.expand(),
            ),
            SvgPicture.string(_moonSvg, width: moon, height: moon),
          ],
        ),
      ),
    );
  }
}

/// Soft teal wash background (Stitch atmospheric).
class LulunaAtmosphericBackground extends StatelessWidget {
  const LulunaAtmosphericBackground({
    super.key,
    required this.child,
    this.studentHome = false,
  });

  final Widget child;

  /// Öğrenci ana için çapraz wash; diğer ekranlar dikey soft teal.
  final bool studentHome;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: studentHome ? Alignment.topLeft : Alignment.topCenter,
          end: studentHome ? Alignment.bottomRight : Alignment.bottomCenter,
          colors: [
            LulunaColors.surface,
            studentHome
                ? LulunaColors.atmosphericStudent
                : LulunaColors.atmosphericEnd,
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Beyaz kart + modern kurumsal lacivert gölgesi (Standart 20px köşe).
class LulunaCard extends StatelessWidget {
  const LulunaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? LulunaColors.surfaceContainerLowest,
        borderRadius: LulunaRadius.cardBorder,
        border: elevated
            ? null
            : Border.all(
                color: LulunaColors.outlineVariant.withValues(alpha: 0.5),
              ),
        boxShadow: elevated
            ? LulunaShadows.hero
            : LulunaShadows.card,
      ),
      child: child,
    );
  }
}

/// Dokunsal geri bildirim ve yaylanma (spring scale) mikro animasyonu sağlayan sarıcı.
/// Özel eğitimde çocuğun 'dokundum ve başardım' hissini pekiştirir.
class LulunaBouncyTap extends StatefulWidget {
  const LulunaBouncyTap({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.95,
    this.haptic = true,
    this.duration = const Duration(milliseconds: 120),
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;
  final bool haptic;
  final Duration duration;

  @override
  State<LulunaBouncyTap> createState() => _LulunaBouncyTapState();
}

class _LulunaBouncyTapState extends State<LulunaBouncyTap> {
  bool _pressed = false;

  void _onTapDown(TapDownDetails _) {
    if (widget.onTap == null) return;
    setState(() => _pressed = true);
    if (widget.haptic) {
      unawaited(HapticFeedback.lightImpact());
    }
  }

  void _onTapUp(TapUpDetails _) {
    if (_pressed) setState(() => _pressed = false);
  }

  void _onTapCancel() {
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scaleDown : 1.0,
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Giriş/Kayıt segmented control (Stitch pill tabs).
class LulunaSegmentedTabs extends StatelessWidget {
  const LulunaSegmentedTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: LulunaColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Material(
                color: i == index
                    ? LulunaColors.surfaceContainerLowest
                    : Colors.transparent,
                elevation: i == index ? 1 : 0,
                shadowColor: Colors.black.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onChanged(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: i == index
                                ? LulunaColors.onSurface
                                : LulunaColors.onSurfaceVariant,
                            fontWeight:
                                i == index ? FontWeight.w600 : FontWeight.w500,
                          ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class LulunaIconBadge extends StatelessWidget {
  const LulunaIconBadge({
    super.key,
    required this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.size = 40,
  });

  final IconData icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? LulunaColors.secondaryContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: size * 0.5,
        color: foregroundColor ?? LulunaColors.onSecondaryContainer,
      ),
    );
  }
}

/// Ayarlar bölüm başlığı (uppercase label).
class LulunaSectionLabel extends StatelessWidget {
  const LulunaSectionLabel(
    this.text, {
    super.key,
    this.color,
  });

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.4,
              color: color ?? LulunaColors.onSurfaceVariant,
            ),
      ),
    );
  }
}

/// Gruplanmış ayarlar listesi.
class LulunaSettingsGroup extends StatelessWidget {
  const LulunaSettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LulunaColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: LulunaColors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 68,
                color: LulunaColors.outlineVariant.withValues(alpha: 0.35),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class LulunaSettingsTile extends StatelessWidget {
  const LulunaSettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconBackground,
    this.iconColor,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconBackground;
  final Color? iconColor;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: LulunaIconBadge(
        icon: icon,
        backgroundColor: iconBackground,
        foregroundColor: iconColor,
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: titleColor ?? LulunaColors.onSurface,
            ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: Theme.of(context).textTheme.labelSmall,
            ),
      trailing: trailing,
    );
  }
}

class LulunaPrimaryButton extends StatelessWidget {
  const LulunaPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : (icon == null
            ? Text(label)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22),
                  const SizedBox(width: 8),
                  Text(label),
                ],
              ));

    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: child,
    );
  }
}

/// Outline ikincil CTA — birincil ile aynı yükseklik / radius (56 / 12).
class LulunaSecondaryButton extends StatelessWidget {
  const LulunaSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: LulunaColors.button,
            ),
          )
        : (icon == null
            ? Text(label)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22),
                  const SizedBox(width: 8),
                  Text(label),
                ],
              ));

    return OutlinedButton(
      onPressed: busy ? null : onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
      ),
      child: child,
    );
  }
}

/// Ortak onay diyaloğu — çıkış / silme gibi yıkıcı işlemler için.
Future<bool> showLulunaConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  String confirmLabel = 'Onayla',
  String cancelLabel = 'Vazgeç',
  bool destructive = false,
  bool stacked = false,
  IconData? icon,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x73191C1D),
    builder: (ctx) {
      if (!stacked) {
        return AlertDialog(
          backgroundColor: LulunaColors.surfaceContainerLowest,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(cancelLabel),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: LulunaColors.error,
                      foregroundColor: LulunaColors.onError,
                      minimumSize: const Size(0, 40),
                    )
                  : FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      }
      return Dialog(
        backgroundColor: LulunaColors.surfaceContainerLowest,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8ECFB),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: LulunaColors.primaryContainer),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(
                      color: LulunaColors.onSurfaceVariant,
                      height: 1.4,
                    ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: destructive
                        ? LulunaColors.error
                        : LulunaColors.button,
                    foregroundColor: LulunaColors.onError,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  icon: Icon(icon ?? Icons.check, size: 20),
                  label: Text(confirmLabel),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: LulunaColors.surfaceContainerLow,
                    foregroundColor: LulunaColors.onSurface,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(cancelLabel),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Öğrenci / veli / öğretmen panellerindeki ortak çıkış onayı.
Future<bool> showLulunaLogoutDialog(
  BuildContext context, {
  required String body,
}) {
  return showLulunaConfirmDialog(
    context,
    title: 'Çıkış yapılsın mı?',
    body: body,
    confirmLabel: 'Çıkış yap',
    stacked: true,
    icon: Icons.logout,
    destructive: true,
  );
}

/// Markaya uygun yüzen bildirim (siyah SnackBar yerine).
void showLulunaSnack(
  BuildContext context, {
  required String message,
  IconData icon = Icons.check_circle_rounded,
  bool isError = false,
  Duration duration = const Duration(seconds: 4),
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  final accent = isError ? LulunaColors.error : LulunaColors.primary;
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      duration: duration,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      padding: EdgeInsets.zero,
      content: Material(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: accent.withValues(alpha: 0.22),
            ),
            boxShadow: LulunaShadows.card,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: LulunaColors.onSurface,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
