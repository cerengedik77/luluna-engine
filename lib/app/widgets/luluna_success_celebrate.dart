import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../theme.dart';
import 'lottie_prefetch.dart';
import 'luluna_ui.dart';

/// Doğru cevap / başarı — Success animasyonu + Tebrikler.
/// Boyut, birincil “Devam Et” butonu (~56) ile uyumlu.
class LulunaSuccessCelebrate extends StatefulWidget {
  const LulunaSuccessCelebrate({super.key, this.trailing});

  /// Örn. “Sonraki” butonu (puzzle).
  final Widget? trailing;

  @override
  State<LulunaSuccessCelebrate> createState() => _LulunaSuccessCelebrateState();
}

class _LulunaSuccessCelebrateState extends State<LulunaSuccessCelebrate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..forward();

  late final Animation<double> _scale = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.96, end: 1).animate(_scale),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.55, end: 1).animate(_scale),
        child: LulunaCard(
          color: LulunaColors.secondaryContainer,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: Lottie.asset(
                    LulunaLottiePrefetch.success,
                    fit: BoxFit.contain,
                    repeat: false,
                    frameRate: FrameRate.max,
                    frameBuilder: (context, child, composition) {
                      if (composition == null) {
                        return const Icon(
                          Icons.check_circle_rounded,
                          size: 28,
                          color: LulunaColors.onSecondaryContainer,
                        );
                      }
                      return child;
                    },
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.check_circle_rounded,
                      size: 28,
                      color: LulunaColors.onSecondaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Tebrikler!',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: LulunaColors.onSecondaryContainer,
                      ),
                ),
                if (widget.trailing != null) ...[
                  const Spacer(),
                  widget.trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
