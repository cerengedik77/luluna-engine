import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/widgets/luluna_ui.dart';
import '../../data/providers.dart';

/// İlk kurulumda bir kez; ardından SharedPreferences.
final welcomeGateProvider =
    NotifierProvider<WelcomeGateNotifier, bool>(WelcomeGateNotifier.new);

class WelcomeGateNotifier extends Notifier<bool> {
  WelcomeGateNotifier({this.startPassed});

  /// Testlerde prefs’i atlamak için. Null ise kalıcı değeri oku.
  final bool? startPassed;

  static const prefsKey = 'welcome_intro_passed_v1';

  @override
  bool build() {
    if (startPassed != null) return startPassed!;
    return ref.read(sharedPreferencesProvider).getBool(prefsKey) ?? false;
  }

  Future<void> pass() async {
    // Önce state — router hemen /auth’a izin versin; sonra kalıcı yaz.
    state = true;
    await ref.read(sharedPreferencesProvider).setBool(prefsKey, true);
  }
}

/// Tek ekran karşılama — hilal hero + dalga (Luluna paleti).
class WelcomeIntroScreen extends ConsumerWidget {
  const WelcomeIntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            flex: 11,
            child: ClipPath(
              clipper: const _WelcomeWaveClipper(),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      LulunaColors.button,
                      Color(0xFF1B2F68),
                      LulunaColors.primaryDeep,
                    ],
                    stops: [0.0, 0.55, 1.0],
                  ),
                ),
                child: CustomPaint(
                  painter: _CrescentFieldPainter(),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 9,
            child: Padding(
              padding: EdgeInsets.fromLTRB(28, 8, 28, 20 + bottomInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LuLuna’ya Hoş Geldiniz',
                    style: textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 34,
                      height: 1.15,
                      letterSpacing: -0.8,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Çocuk etkinliklerle öğrenir, veli evden takip eder.',
                    style: textTheme.bodyLarge?.copyWith(
                      fontSize: 16,
                      height: 1.45,
                      fontWeight: FontWeight.w400,
                      color: LulunaColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Acele yok. Kendi ritminizde, yanınızdayız.',
                    style: textTheme.bodyLarge?.copyWith(
                      fontSize: 16,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                  const Spacer(),
                  LulunaPrimaryButton(
                    label: 'Devam',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () async {
                      await ref.read(welcomeGateProvider.notifier).pass();
                      if (context.mounted) context.go('/auth');
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeWaveClipper extends CustomClipper<Path> {
  const _WelcomeWaveClipper();

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..lineTo(0, h * 0.78)
      ..cubicTo(
        w * 0.22,
        h * 0.98,
        w * 0.42,
        h * 0.62,
        w * 0.68,
        h * 0.78,
      )
      ..cubicTo(
        w * 0.86,
        h * 0.90,
        w * 0.94,
        h * 0.86,
        w,
        h * 0.80,
      )
      ..lineTo(w, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _CrescentFieldPainter extends CustomPainter {
  const _CrescentFieldPainter();

  static Path _crescent(double r) {
    final outer = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
    final inner = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(r * 0.38, -r * 0.12),
          radius: r * 0.78,
        ),
      );
    return Path.combine(PathOperation.difference, outer, inner);
  }

  void _drawCrescent(
    Canvas canvas,
    Offset at,
    double r,
    double radians,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(radians);
    canvas.drawPath(_crescent(r), paint);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = LulunaColors.moon.withValues(alpha: 0.22);
    final fillSoft = Paint()
      ..style = PaintingStyle.fill
      ..color = LulunaColors.moon.withValues(alpha: 0.12);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = LulunaColors.moon.withValues(alpha: 0.45);

    _drawCrescent(
      canvas,
      Offset(size.width * 0.22, size.height * 0.28),
      78,
      -0.35,
      fill,
    );
    _drawCrescent(
      canvas,
      Offset(size.width * 0.78, size.height * 0.18),
      110,
      0.55,
      fillSoft,
    );
    _drawCrescent(
      canvas,
      Offset(size.width * 0.62, size.height * 0.48),
      64,
      2.4,
      stroke,
    );
    _drawCrescent(
      canvas,
      Offset(size.width * 0.12, size.height * 0.58),
      48,
      1.1,
      stroke,
    );
    _drawCrescent(
      canvas,
      Offset(size.width * 0.88, size.height * 0.52),
      42,
      -1.2,
      fill,
    );
    _drawCrescent(
      canvas,
      Offset(size.width * 0.48, size.height * 0.22),
      28,
      0.2,
      stroke,
    );
    _drawCrescent(
      canvas,
      Offset(size.width * 0.38, size.height * 0.62),
      36,
      3.5,
      fillSoft,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
