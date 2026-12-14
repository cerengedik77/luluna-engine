import 'package:flutter/material.dart';

import '../../../app/theme.dart';

const _kImg = 'assets/curriculum/images';

/// Örüntü / mantık jetonu: renk dolgusu, şekil veya kart görseli (yazı yok).
abstract final class CognitionVisuals {
  static const colors = <String, Color>{
    'kırmızı': Color(0xFFE53935),
    'mavi': Color(0xFF1E88E5),
    'yeşil': Color(0xFF43A047),
    'sarı': Color(0xFFFDD835),
  };

  static const images = <String, String>{
    'Elma': '$_kImg/cog_elma.webp',
    'Armut': '$_kImg/cog_armut.webp',
    'Muz': '$_kImg/cog_muz.webp',
    'Araba': '$_kImg/cog_araba.webp',
    'Kedi': '$_kImg/cog_kedi.webp',
    'Köpek': '$_kImg/cog_kopek.webp',
    'Kuş': '$_kImg/cog_kus.webp',
    'Masa': '$_kImg/cog_masa.webp',
    'Tohum': '$_kImg/cog_seq_tohum.webp',
    'Filiz': '$_kImg/cog_seq_filiz.webp',
    'Ağaç': '$_kImg/cog_seq_agac.webp',
    'Yumurta': '$_kImg/cog_seq_yumurta.webp',
    'Civciv': '$_kImg/cog_seq_civciv.webp',
    'Tavuk': '$_kImg/cog_seq_tavuk.webp',
    'Sabah': '$_kImg/cog_seq_sabah.webp',
    'Öğle': '$_kImg/cog_seq_ogle.webp',
    'Akşam': '$_kImg/cog_seq_aksam.webp',
    'Kar': '$_kImg/cog_seq_kar.webp',
    'Kardan adam': '$_kImg/cog_seq_kardan_adam.webp',
    'Erime': '$_kImg/cog_seq_erime.webp',
    'Bebek': '$_kImg/cog_seq_bebek.webp',
    'Çocuk': '$_kImg/cog_seq_cocuk.webp',
    'Yetişkin': '$_kImg/cog_seq_yetiskin.webp',
    'Hamur': '$_kImg/cog_seq_hamur.webp',
    'Fırın': '$_kImg/cog_seq_firin.webp',
    'Ekmek': '$_kImg/cog_seq_ekmek.webp',
    // 4 adım
    'Uyanmak': '$_kImg/cog_seq_uyanmak.webp',
    'Yüz yıkamak': '$_kImg/cog_seq_yuz_yikamak.webp',
    'Kahvaltı': '$_kImg/cog_seq_kahvalti.webp',
    'Okula gitmek': '$_kImg/cog_seq_okula_gitmek.webp',
    'Kirli çamaşır': '$_kImg/cog_seq_kirli_camasir.webp',
    'Yıkama': '$_kImg/cog_seq_yikama.webp',
    'Asma': '$_kImg/cog_seq_asma.webp',
    'Temiz kıyafet': '$_kImg/cog_seq_temiz_kiyafet.webp',
    'Alışveriş': '$_kImg/cog_seq_alisveris.webp',
    'Sebze yıkama': '$_kImg/cog_seq_sebze_yikama.webp',
    'Doğrama': '$_kImg/cog_seq_dograma.webp',
    'Pişirme': '$_kImg/cog_seq_pisirme.webp',
    'Tohum ekmek': '$_kImg/cog_seq_tohum_ekmek.webp',
    'Sulamak': '$_kImg/cog_seq_sulamak.webp',
    'Büyümek': '$_kImg/cog_seq_buyumek.webp',
    'Çiçek açmak': '$_kImg/cog_seq_cicek_acmak.webp',
    'Otobüse binmek': '$_kImg/cog_seq_otobuse_binmek.webp',
    'Yolculuk': '$_kImg/cog_seq_yolculuk.webp',
    'İnmek': '$_kImg/cog_seq_inmek.webp',
    'Eve varmak': '$_kImg/cog_seq_eve_varmak.webp',
  };

  static String _key(String token) => token.trim().toLowerCase();

  static Color? colorOf(String token) => colors[_key(token)];

  static String? imageOf(String token) => images[token.trim()];

  static bool isShape(String token) =>
      token == '●' || token == '■' || token == '▲' || token == '◆';
}

class CognitionTokenChip extends StatelessWidget {
  const CognitionTokenChip({
    super.key,
    required this.token,
    this.size = 56,
  });

  final String token;

  /// Kenar uzunluğu. `null` ise ebeveynin verdiği alanı doldurur.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final fixed = size;
    if (fixed != null) return _at(fixed);
    return LayoutBuilder(
      builder: (context, constraints) {
        final shortest = constraints.biggest.shortestSide;
        final s = shortest.isFinite && shortest > 0 ? shortest : 56.0;
        return _at(s);
      },
    );
  }

  Widget _at(double size) {
    final radius = size >= 96 ? 20.0 : 12.0;
    if (token == '?') {
      return Semantics(
        label: 'eksik',
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: LulunaColors.outlineVariant,
              width: 2,
            ),
          ),
          child: Icon(
            Icons.help_outline,
            size: size * 0.4,
            color: LulunaColors.onSurfaceVariant.withValues(alpha: 0.45),
          ),
        ),
      );
    }

    final color = CognitionVisuals.colorOf(token);
    if (color != null) {
      return Semantics(
        label: token,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF333333), width: 1.5),
          ),
        ),
      );
    }

    final image = CognitionVisuals.imageOf(token);
    if (image != null) {
      return Semantics(
        label: token,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: size,
            height: size,
            child: Image.asset(
              image,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  _FallbackLabel(token: token, size: size),
            ),
          ),
        ),
      );
    }

    if (CognitionVisuals.isShape(token)) {
      return Semantics(
        label: token,
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _ShapePainter(token)),
        ),
      );
    }

    return _FallbackLabel(token: token, size: size);
  }
}

class _FallbackLabel extends StatelessWidget {
  const _FallbackLabel({required this.token, required this.size});

  final String token;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: LulunaColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LulunaColors.outlineVariant),
      ),
      child: Text(
        token,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter(this.token);

  final String token;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = LulunaColors.primary;
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.34;
    switch (token) {
      case '●':
        canvas.drawCircle(c, r, paint);
      case '■':
        canvas.drawRect(
          Rect.fromCenter(center: c, width: r * 1.7, height: r * 1.7),
          paint,
        );
      case '▲':
        final path = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r, c.dy + r)
          ..lineTo(c.dx - r, c.dy + r)
          ..close();
        canvas.drawPath(path, paint);
      case '◆':
        final path = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r, c.dy)
          ..close();
        canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ShapePainter oldDelegate) =>
      oldDelegate.token != token;
}
